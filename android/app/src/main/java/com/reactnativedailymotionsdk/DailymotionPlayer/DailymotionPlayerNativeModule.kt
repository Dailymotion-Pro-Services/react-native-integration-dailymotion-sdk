package com.reactnativedailymotionsdk.DailymotionPlayer

import android.util.Log
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.bridge.ReactContextBaseJavaModule
import com.facebook.react.bridge.ReactMethod
import com.facebook.react.bridge.UiThreadUtil
import com.facebook.react.uimanager.UIManagerHelper

class DailymotionPlayerNativeModule(reactContext: ReactApplicationContext?) :
    ReactContextBaseJavaModule(reactContext) {
    override fun getName(): String {
        return "DailymotionPlayerNative"
    }

    private fun withPlayerView(reactTag: Int, action: (DailymotionPlayerNativeView) -> Unit) {
        // Works on both Fabric (New Architecture) and Paper: resolve the view on the UI thread.
        UiThreadUtil.runOnUiThread {
            val uiManager = UIManagerHelper.getUIManagerForReactTag(reactApplicationContext, reactTag)
            val playerView = try {
                uiManager?.resolveView(reactTag) as? DailymotionPlayerNativeView
            } catch (e: Exception) {
                Log.w("--DailymotionPlayer--", "Unable to resolve view for tag $reactTag", e)
                null
            }
            if (playerView != null) {
                action(playerView)
            } else {
                Log.w("--DailymotionPlayer--", "No DailymotionPlayerNativeView found for tag $reactTag")
            }
        }
    }

    @ReactMethod
    fun loadContent(reactTag: Int, videoId: String, playlistId: String?, startTime: Double) {
        withPlayerView(reactTag) { playerView ->
            playerView.loadContent(videoId, playlistId, startTime)
        }
    }

    @ReactMethod
    fun play(reactTag: Int) {
        withPlayerView(reactTag) { playerView ->
            playerView.play()
        }
    }

    @ReactMethod
    fun pause(reactTag: Int) {
        withPlayerView(reactTag) { playerView ->
            playerView.pause()
        }
    }

    @ReactMethod
    fun setFullscreen(reactTag: Int, fullscreen: Boolean, orientation: String) {
        withPlayerView(reactTag) { playerView ->
            playerView.setFullscreen(fullscreen, orientation)
        }
    }

    @ReactMethod
    fun setSubtitles(reactTag: Int, wantedSubtitle: String) {
        withPlayerView(reactTag) { playerView ->
            playerView.setSubtitles(wantedSubtitle)
        }
    }
    
    @ReactMethod
    fun setQuality(reactTag: Int, wantedQuality: String) {
        withPlayerView(reactTag) { playerView ->
            playerView.setQuality(wantedQuality)
        }
    }

    @ReactMethod
    fun seekTo(reactTag: Int, time: Double) {
        withPlayerView(reactTag) { playerView ->
            playerView.seekTo(time)
        }
    }

    @ReactMethod
    fun setMute(reactTag: Int, mute: Boolean) {
        withPlayerView(reactTag) { playerView ->
            playerView.setMute(mute)
        }
    }

//     @ReactMethod
//     fun setCustomConfig(reactTag: Int, customConfig: Map<String, String>) {
//         withPlayerView(reactTag) { playerView ->
//             playerView.setCustomConfig(customConfig)
//         }
//     }

    @ReactMethod
    fun setPlaybackSpeed(reactTag: Int, playbackSpeed: Double) {
        withPlayerView(reactTag) { playerView ->
            playerView.setPlaybackSpeed(playbackSpeed)
        }
    }

    @ReactMethod
    fun setScaleMode(reactTag: Int, wantedScaleMode: String) {
        withPlayerView(reactTag) { playerView ->
            playerView.setScaleMode(wantedScaleMode)
        }
    }

//     @ReactMethod
//     fun getState(reactTag: Int, callback: PlayerView.PlayerStateCallback) {
//         withPlayerView(reactTag) { playerView ->
//             playerView.getState(callback)
//         }
//     }

//     @ReactMethod
//     fun setLogLevel(reactTag: Int, logLevel: LogLevel) {
//         withPlayerView(reactTag) { playerView ->
//             playerView.setLogLevel(logLevel)
//         }
//     }

    @ReactMethod
    fun destroy(reactTag: Int) {
        withPlayerView(reactTag) { playerView ->
            playerView.destroy()
        }
    }
}
