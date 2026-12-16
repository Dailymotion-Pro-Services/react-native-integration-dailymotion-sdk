import Foundation
import UIKit
import DailymotionPlayerSDK

@objc(DailymotionPlayerNativeView)
class DailymotionPlayerNativeView: UIView, DMVideoDelegate, DMAdDelegate {
  // MARK: Properties
  static var viewRegistry: [NSNumber: DailymotionPlayerNativeView] = [:]
  private static let creationQueue = DispatchQueue(label: "com.dailymotion.player.creation", qos: .userInitiated)

  var playerView: DMPlayerView?
  private var playerInitialized = false
  private var isCreatingPlayer = false
  private var playerSetupRetries = 0
  // The SDK can fail setup on a cold WebView start: retry a few times before reporting the error.
  private let maxPlayerSetupRetries = 2
  private let playerSetupRetryDelay: TimeInterval = 1.0

  // MARK: React Props & Methods
  @objc var playerId = "" {
    didSet {
      if playerId != oldValue {
        playerSetupRetries = 0
      }
      updateViewIfNeeded()
    }
  }

  @objc var videoId = "" {
    didSet {
      updateViewIfNeeded()
    }
  }

  @objc var playlistId = "" {
    didSet {
      updateViewIfNeeded()
    }
  }

  @objc var playerParameters: NSDictionary = [:] {
    didSet {
      updateViewIfNeeded()
    }
  }

  @objc var onEvent: RCTBubblingEventBlock?

  @objc func loadContent(videoId: String, playlistId: String, startTime: NSNumber) {
    self.playerView?.loadContent(videoId: videoId, playlistId: playlistId, startTime: TimeInterval(truncating: startTime))
  }

  @objc func play() {
    self.playerView?.play()
  }

  @objc func pause() {
    self.playerView?.pause()
  }

  @objc func setFullscreen(_ fullscreen: Bool, orientation: String = "portrait") {
    let orientationEnum: DMPlayerFullscreenOrientation
    switch orientation {
    case "landscapeLeft":
      orientationEnum = .landscapeLeft
    case "landscapeRight":
      orientationEnum = .landscapeRight
    case "portrait":
      orientationEnum = .portrait
    case "upsideDown":
      orientationEnum = .upsidedown
    default:
      orientationEnum = .landscapeLeft
    }
    self.playerView?.setFullscreen(fullscreen: fullscreen, orientation: orientationEnum)
  }

  @objc func setSubtitles(_ code: String) {
    self.playerView?.setSubtitles(code: code)
  }

  @objc func setQuality(_ quality: String) {
    self.playerView?.setQuality(level: quality)
  }

  @objc func seekTo(_ to: NSNumber) {
    self.playerView?.seek(to: TimeInterval(truncating: to))
  }

  @objc func setMute(_ mute: Bool) {
    // SDK 1.6 removed setMute(mute:): mute/unmute through the player volume (0.0 - 1.0).
    self.playerView?.setVolume(mute ? 0.0 : 1.0)
  }

  @objc func setPlaybackSpeed(_ speed: Double) {
    self.playerView?.setPlaybackSpeed(speed: speed)
  }

  @objc func setScaleMode(_ mode: String) {
    let scaleModeEnum: DMPlayerParameters.ScaleMode
    switch mode {
    case "fit":
      scaleModeEnum = .fit
    case "fill":
      scaleModeEnum = .fill
    case "fillLeft":
      scaleModeEnum = .fillLeft
    case "fillRight":
      scaleModeEnum = .fillRight
    case "fillTop":
      scaleModeEnum = .fillTop
    case "fillBottom":
      scaleModeEnum = .fillBottom
    default:
      scaleModeEnum = .fit
    }
    self.playerView?.setScaleMode(scaleMode: scaleModeEnum)
  }

  @objc func destroy() {
    playerView?.removeFromSuperview()
    playerView = nil
    playerInitialized = false
    if let tag = reactTag {
      DailymotionPlayerNativeView.viewRegistry.removeValue(forKey: tag)
    }
  }

  // MARK: Method Invocation
  func invokeMethod(_ methodName: String, with argument: Any?) {
    switch methodName {
    case "loadContent":
      if let args = argument as? [String: Any],
         let videoId = args["videoId"] as? String,
         let playlistId = args["playlistId"] as? String,
         let startTime = args["startTime"] as? NSNumber {
        self.loadContent(videoId: videoId, playlistId: playlistId, startTime: startTime)
      }
    case "play":
      self.play()
    case "pause":
      self.pause()
    case "setMute":
      if let mute = argument as? Bool {
        self.setMute(mute)
      }
    case "setQuality":
      if let quality = argument as? String {
        self.setQuality(quality)
      }
    case "seekTo":
      if let to = argument as? NSNumber {
        self.seekTo(to)
      }
    case "setScaleMode":
      if let mode = argument as? String {
        self.setScaleMode(mode)
      }
    case "setFullscreen":
      if let args = argument as? [String: Any],
         let fullscreen = args["fullscreen"] as? Bool,
         let orientation = args["orientation"] as? String {
        self.setFullscreen(fullscreen, orientation: orientation)
      }
    case "setSubtitles":
      if let code = argument as? String {
        self.setSubtitles(code)
      }
    case "setPlaybackSpeed":
      if let speed = argument as? Double {
        self.setPlaybackSpeed(speed)
      }
    case "destroy":
      self.destroy()
    default:
      print("[DM] Method \(methodName) not implemented")
    }
  }

  // MARK: Initialization
  override init(frame: CGRect) {
    super.init(frame: frame)
  }

  required init?(coder aDecoder: NSCoder) {
    super.init(coder: aDecoder)
  }

  // MARK: View lifecycle — self-register for imperative dispatch
  override func didMoveToWindow() {
    super.didMoveToWindow()
    guard let tag = reactTag else { return }
    if window != nil {
      DailymotionPlayerNativeView.viewRegistry[tag] = self
      retryPlayerIfNeeded()
    } else {
      DailymotionPlayerNativeView.viewRegistry.removeValue(forKey: tag)
    }
  }

  // MARK: Player Initialization
  func initPlayer() {
    if playerInitialized || isCreatingPlayer { return }
    if videoId.isEmpty || playerId.isEmpty { return }

    isCreatingPlayer = true
    print("[DM] Creating player — playerId: \(playerId), videoId: \(videoId)")

    let playerId = self.playerId
    let videoId = self.videoId
    let parameters = buildPlayerParameters()

    DailymotionPlayerNativeView.creationQueue.async { [weak self] in
      let semaphore = DispatchSemaphore(value: 0)
      DispatchQueue.main.async {
        Dailymotion.createPlayer(
          playerId: playerId,
          videoId: videoId,
          playerParameters: parameters,
          playerDelegate: self,
          videoDelegate: self,
          adDelegate: self,
          logLevels: [.all]
        ) { [weak self] playerView, error in
          defer { semaphore.signal() }
          guard let self = self else { return }
          self.isCreatingPlayer = false
          if let error = error {
            self.handlePlayerError(error: error)
            if self.playerSetupRetries < self.maxPlayerSetupRetries && self.window != nil {
              self.playerSetupRetries += 1
              print("[DM] Retrying player setup (\(self.playerSetupRetries)/\(self.maxPlayerSetupRetries))")
              DispatchQueue.main.asyncAfter(deadline: .now() + self.playerSetupRetryDelay) { [weak self] in
                // If the view left the window meanwhile, didMoveToWindow() creates the player later.
                guard let self = self, self.window != nil else { return }
                self.initPlayer()
              }
            } else if self.window == nil {
              // Not a final failure: didMoveToWindow() creates the player again.
              print("[DM] Setup failed while off-window, waiting for didMoveToWindow")
            } else {
              self.sendEvent("playerDidFailWithError", ["error": error.localizedDescription])
            }
          } else if let playerView = playerView {
            self.playerSetupRetries = 0
            guard self.window != nil else {
              // The view was removed while the player was being set up: drop the player.
              print("[DM] View removed during setup, dropping the new player")
              return
            }
            self.playerInitialized = true
            DispatchQueue.main.async {
              self.addPlayerView(playerView: playerView)
            }
          }
        }
      }
      semaphore.wait()
    }
  }

  // SDK 1.6 dropped the `mute` player parameter: it is applied with setVolume() once the player is ready.
  private var initialMute: Bool {
    return (playerParameters["mute"] as? Bool) ?? false
  }

  private func buildPlayerParameters() -> DMPlayerParameters {
    var startTime: TimeInterval = 0
    var loop = false
    var scaleMode: DMPlayerParameters.ScaleMode = .fit
    var defaultFullscreenOrientation: DMPlayerFullscreenOrientation = .landscapeLeft
    var allowPIP = true
    var allowIDFA = true
    var customConfig: [String: String] = [:]

    if let customConfigValue = playerParameters["customConfig"] as? [String: Any] {
      for (key, value) in customConfigValue {
        if let stringValue = value as? String {
          customConfig[key] = stringValue
        } else {
          print("[DM] Skipping customConfig key '\(key)' because its value is not a string")
        }
      }
    }

    if let v = playerParameters["startTime"] as? NSNumber { startTime = TimeInterval(truncating: v) }
    if let v = playerParameters["loop"] as? Bool { loop = v }
    if let v = playerParameters["scaleMode"] as? String {
      scaleMode = DMPlayerParameters.ScaleMode(rawValue: v) ?? .fit
    }
    if let v = playerParameters["defaultFullscreenOrientation"] as? String {
      switch v {
      case "landscapeLeft":  defaultFullscreenOrientation = .landscapeLeft
      case "landscapeRight": defaultFullscreenOrientation = .landscapeRight
      case "portrait":       defaultFullscreenOrientation = .portrait
      case "upsideDown":     defaultFullscreenOrientation = .upsidedown
      default:               defaultFullscreenOrientation = .landscapeLeft
      }
    }
    if let v = playerParameters["allowIDFA"] as? Bool { allowIDFA = v }
    if let v = playerParameters["allowPIP"] as? Bool { allowPIP = v }

    return DMPlayerParameters(
      customConfig: customConfig,
      scaleMode: scaleMode,
      startTime: startTime,
      loop: loop,
      allowIDFA: allowIDFA,
      allowPIP: allowPIP,
      defaultFullscreenOrientation: defaultFullscreenOrientation
    )
  }

  // MARK: Player View
  private func addPlayerView(playerView: DMPlayerView) {
    self.playerView = playerView
    playerView.translatesAutoresizingMaskIntoConstraints = true
    self.addSubview(playerView)
    playerView.frame = self.bounds
    if initialMute {
      playerView.setVolume(0.0)
    }
    print("[DM] Player view added")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    playerView?.frame = self.bounds
  }

  private func updateViewIfNeeded() {
    if !playerInitialized && !videoId.isEmpty && !playerId.isEmpty {
      Task { initPlayer() }
    }
  }

  // Retry is bounded (maxPlayerSetupRetries) while the view is on-window; when it leaves
  // mid-retry, initPlayer() is re-entered here on reattach instead of being lost.
  private func retryPlayerIfNeeded() {
    if !playerInitialized && !isCreatingPlayer && !videoId.isEmpty && !playerId.isEmpty {
      initPlayer()
    }
  }

  // MARK: Error Handling
  private func handlePlayerError(error: Error) {
    switch error {
    case PlayerError.advertisingModuleMissing:
      break
    case PlayerError.stateNotAvailable:
      break
    case PlayerError.underlyingRemoteError(let error):
      print("[DM] Player Error: \(error)")
    default:
      print("[DM] Player Error: \(error.localizedDescription)")
    }
  }

  // MARK: Event Handling
  func sendEvent(_ eventName: String, _ data: [String: Any] = [:]) {
    guard let onEvent = self.onEvent else { return }
    var eventData = data
    eventData["event"] = eventName
    onEvent(eventData)
  }
}

// MARK: DMPlayerDelegate
extension DailymotionPlayerNativeView: DMPlayerDelegate {
  func findViewController() -> UIViewController? {
    var responder: UIResponder? = self
    while let currentResponder = responder {
      if let viewController = currentResponder as? UIViewController {
        return viewController
      }
      responder = currentResponder.next
    }
    return nil
  }

  /// Walks down from a root view controller to the one actually visible on screen,
  /// so ads/fullscreen present on top of whatever is currently shown rather than a
  /// stale ancestor hidden behind a modal, nav push, or tab switch.
  private func visibleViewController(from root: UIViewController) -> UIViewController {
    if let presented = root.presentedViewController {
      return visibleViewController(from: presented)
    }
    if let nav = root as? UINavigationController, let top = nav.visibleViewController {
      return visibleViewController(from: top)
    }
    if let tab = root as? UITabBarController, let selected = tab.selectedViewController {
      return visibleViewController(from: selected)
    }
    return root
  }

  /// Resolves a view controller to present ads/fullscreen on, with fallbacks beyond the
  /// immediate responder chain: a partner app's own view hierarchy (modals, custom nav/tab
  /// wrapping, screen/portal libraries, or attachment timing) may not put a UIViewController
  /// directly above this bare UIView when the SDK requests one.
  func resolveViewController() -> UIViewController? {
    if let viewController = self.findViewController() {
      return viewController
    }
    if let root = self.window?.rootViewController {
      return visibleViewController(from: root)
    }
    for scene in UIApplication.shared.connectedScenes {
      guard let windowScene = scene as? UIWindowScene else { continue }
      for window in windowScene.windows where window.isKeyWindow {
        if let root = window.rootViewController {
          return visibleViewController(from: root)
        }
      }
    }
    return nil
  }

  func playerWillPresentFullscreenViewController(_ player: DMPlayerView) -> UIViewController? {
    return self.resolveViewController()
  }

  func playerWillPresentAdInParentViewController(_ player: DMPlayerView) -> UIViewController {
    guard let viewController = self.resolveViewController() else {
      sendEvent("playerDidFailWithError", ["error": "No parent view controller found in the view hierarchy."])
      fatalError("[DM] No parent view controller found in the view hierarchy.")
    }
    return viewController
  }

  func player(_ player: DailymotionPlayerSDK.DMPlayerView, openUrl url: URL) {
    sendEvent("playerOpenUrl", ["url": url.absoluteString])
  }

  func player(_ player: DMPlayerView, didFailWithError error: Error) {
    sendEvent("playerDidFailWithError", ["error": error.localizedDescription])
  }

  func player(_ player: DMPlayerView, didChangeControls isVisible: Bool) {
    sendEvent("playerDidChangeControls", ["isVisible": isVisible])
  }

  func playerDidStart(_ player: DMPlayerView) {
    sendEvent("playerDidStart")
  }

  func playerDidEnd(_ player: DMPlayerView) {
    sendEvent("playerDidEnd")
  }

  func player(_ player: DMPlayerView, didChangeVideo changedVideoEvent: PlayerVideoChangeEvent) {
    sendEvent("playerDidChangeVideo", ["videoId": changedVideoEvent.videoId])
  }

  func player(_ player: DMPlayerView, didChangeVolume volume: Double, _ muted: Bool) {
    sendEvent("playerDidChangeVolume", ["volume": volume, "muted": muted])
  }

  func playerDidCriticalPathReady(_ player: DMPlayerView) {
    sendEvent("playerDidCriticalPathReady")
  }

  func player(_ player: DMPlayerView, didReceivePlaybackPermission playbackPermission: PlayerPlaybackPermission) {
    sendEvent("playerDidReceivePlaybackPermission")
  }

  func player(_ player: DMPlayerView, didChangePresentationMode presentationMode: DMPlayerView.PresentationMode) {
    sendEvent("playerDidChangePresentationMode")
    if presentationMode == .inline {
      if playerView?.superview !== self {
        playerView?.removeFromSuperview()
        if let pv = playerView { addSubview(pv) }
      }
      setNeedsLayout()
    }
  }

  func player(_ player: DMPlayerView, didChangeScaleMode scaleMode: String) {
    sendEvent("playerDidChangeScaleMode", ["scaleMode": scaleMode])
  }
}

// MARK: DMVideoDelegate
extension DailymotionPlayerNativeView {
  func video(_ player: DMPlayerView, didChangeSubtitles subtitles: String) {
    sendEvent("videoDidChangeSubtitles", ["subtitles": subtitles])
  }

  func video(_ player: DMPlayerView, didReceiveSubtitlesList subtitlesList: [String]) {
    sendEvent("videoDidReceiveSubtitlesList", ["subtitlesList": subtitlesList])
  }

  func video(_ player: DMPlayerView, didChangeDuration duration: Double) {
    sendEvent("videoDidChangeDuration", ["duration": duration])
  }

  func videoDidEnd(_ player: DMPlayerView) {
    sendEvent("videoDidEnd")
  }

  func videoDidPause(_ player: DMPlayerView) {
    sendEvent("videoDidPause")
  }

  func videoDidPlay(_ player: DMPlayerView) {
    sendEvent("videoDidPlay")
  }

  func videoIsPlaying(_ player: DMPlayerView) {
    sendEvent("videoIsPlaying")
  }

  func video(_ player: DMPlayerView, isInProgress progressTime: Double) {
    sendEvent("videoIsInProgress", ["progressTime": progressTime])
  }

  func video(_ player: DMPlayerView, didReceiveQualitiesList qualities: [String]) {
    sendEvent("videoDidReceiveQualitiesList", ["qualities": qualities])
  }

  func video(_ player: DMPlayerView, didChangeQuality quality: String) {
    sendEvent("videoDidChangeQuality", ["quality": quality])
  }

  func video(_ player: DMPlayerView, didSeekEnd time: Double) {
    sendEvent("videoDidSeekEnd")
  }

  func video(_ player: DMPlayerView, didSeekStart time: Double) {
    sendEvent("videoDidSeekStart", ["time": time])
  }

  func videoDidStart(_ player: DMPlayerView) {
    sendEvent("videoDidStart")
  }

  func video(_ player: DMPlayerView, didChangeTime time: Double) {
    sendEvent("videoDidChangeTime", ["time": time])
  }

  func videoIsBuffering(_ player: DMPlayerView) {
    sendEvent("videoIsBuffering")
  }
}

// MARK: DMAdDelegate
extension DailymotionPlayerNativeView {
  func adDidReceiveCompanions(_ player: DMPlayerView) {
    sendEvent("adDidReceiveCompanions")
  }

  func ad(_ player: DMPlayerView, didChangeDuration duration: Double) {
    sendEvent("adDidChangeDuration", ["duration": duration])
  }

  func ad(_ player: DMPlayerView, didEnd adEndEvent: PlayerAdEndEvent) {
    sendEvent("adDidEnd")
  }

  func adDidPause(_ player: DMPlayerView) {
    sendEvent("adDidPause")
  }

  func adDidPlay(_ player: DMPlayerView) {
    sendEvent("adDidPlay")
  }

  func ad(_ player: DMPlayerView, didStart type: String, _ position: String) {
    sendEvent("adDidStart", ["type": type, "position": position])
  }

  func ad(_ player: DMPlayerView, didChangeTime time: Double) {
    sendEvent("adDidChangeTime", ["time": time])
  }

  func adDidImpression(_ player: DMPlayerView) {
    sendEvent("adDidImpression")
  }

  func ad(_ player: DMPlayerView, adDidLoaded adLoadedEvent: PlayerAdLoadedEvent) {
    sendEvent("adDidLoaded")
  }

  func adDidClick(_ player: DMPlayerView) {
    sendEvent("adDidClick")
  }
}
