import Foundation
import SwiftUI

@objc(DailymotionPlayerNative)
class DailymotionPlayerViewFactory: RCTViewManager {

  // Injected by React Native; resolves views on both the New Architecture and the legacy bridge.
  private var _viewRegistry_DEPRECATED: RCTViewRegistry!
  @objc override var viewRegistry_DEPRECATED: RCTViewRegistry! {
    get { _viewRegistry_DEPRECATED }
    set { _viewRegistry_DEPRECATED = newValue }
  }
  
  override static func requiresMainQueueSetup() -> Bool {
    return true
  }

  override func view() -> UIView! {
    return DailymotionPlayerNativeView()
  }

  func dispatchToView(
    reactTag: NSNumber,
    methodName: String,
    argument: Any?
  ) {
    DispatchQueue.main.async {
      guard let rawView = self.viewRegistry_DEPRECATED?.view(forReactTag: reactTag) else {
        print("Error: View not found")
        return
      }
      // Under Fabric, a legacy (non-codegen) component is hosted inside an
      // RCTLegacyViewManagerInteropComponentView wrapper; the registry returns that
      // wrapper, not our view, so unwrap it via paperView() before invoking commands.
      // Called dynamically (rather than importing the ObjC header into the Swift
      // bridging header) since that header pulls in Fabric C++ dependencies that
      // don't resolve through the bridging-header module map.
      let paperViewSelector = Selector(("paperView"))
      let view: UIView
      if rawView.responds(to: paperViewSelector),
         let unwrapped = rawView.perform(paperViewSelector)?.takeUnretainedValue() as? UIView {
        view = unwrapped
      } else {
        view = rawView
      }
      if let view = view as? DailymotionPlayerNativeView {
        view.invokeMethod(methodName, with: argument)
      } else {
        print("Error: View not found")
      }
    }
  }

  @objc func loadContent(_ reactTag: NSNumber, videoId: String, playlistId: String?, startTime: NSNumber) {
    dispatchToView(reactTag: reactTag, methodName: "loadContent", argument: [
      "videoId": videoId,
      "playlistId": playlistId ?? "",
      "startTime": startTime,
    ])
  }

  @objc func play(_ reactTag: NSNumber) {
    dispatchToView(reactTag: reactTag, methodName: "play", argument: nil)
  }

  @objc func pause(_ reactTag: NSNumber) {
    dispatchToView(reactTag: reactTag, methodName: "pause", argument: nil)
  }

  @objc func setMute(_ reactTag: NSNumber, mute: Bool) {
    dispatchToView(reactTag: reactTag, methodName: "setMute", argument: mute)
  }

  @objc func setQuality(_ reactTag: NSNumber, level: String) {
    dispatchToView(reactTag: reactTag, methodName: "setQuality", argument: level)
  }

  @objc func seekTo(_ reactTag: NSNumber, to: NSNumber) {
    dispatchToView(reactTag: reactTag, methodName: "seekTo", argument: to)
  }

  @objc func setScaleMode(_ reactTag: NSNumber, config: String) {
    dispatchToView(reactTag: reactTag, methodName: "setScaleMode", argument: config)
  }

  @objc func setFullscreen(_ reactTag: NSNumber, fullscreen: Bool, orientation: String?) {
    dispatchToView(reactTag: reactTag, methodName: "setFullscreen", argument: [
        "fullscreen": fullscreen,
        "orientation": orientation ?? "portrait"
    ])
  }

  @objc func setSubtitles(_ reactTag: NSNumber, code: String) {
    dispatchToView(reactTag: reactTag, methodName: "setSubtitles", argument: code)
  }

  @objc func setPlaybackSpeed(_ reactTag: NSNumber, speed: Double) {
    dispatchToView(reactTag: reactTag, methodName: "setPlaybackSpeed", argument: speed)
  }
}
