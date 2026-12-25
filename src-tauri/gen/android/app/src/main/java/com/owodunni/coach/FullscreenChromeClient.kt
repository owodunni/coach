package com.owodunni.coach

import android.content.pm.ActivityInfo
import android.graphics.Bitmap
import android.net.Uri
import android.view.View
import android.view.ViewGroup
import android.webkit.ConsoleMessage
import android.webkit.GeolocationPermissions
import android.webkit.JsPromptResult
import android.webkit.JsResult
import android.webkit.PermissionRequest
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebView
import androidx.activity.OnBackPressedCallback
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat

/** From this height on, `isWide` in `Main.elm` shows two pages on a screen on its side. */
private const val TWO_PAGES_MIN_HEIGHT_DP = 480

/** Lets a video fill the screen. Tauri's client refuses that, and does everything else. */
class FullscreenChromeClient(
  private val activity: AppCompatActivity,
  private val tauri: RustWebChromeClient,
) : WebChromeClient() {
  private class Fullscreen(
    val view: View,
    val onBack: OnBackPressedCallback,
    val orientationBefore: Int,
  )

  private var fullscreen: Fullscreen? = null

  private val systemBars
    get() = WindowCompat.getInsetsController(activity.window, activity.window.decorView)

  override fun onShowCustomView(view: View, callback: CustomViewCallback) {
    if (fullscreen != null) return callback.onCustomViewHidden()
    val onBack =
      object : OnBackPressedCallback(true) {
        override fun handleOnBackPressed() {
          onHideCustomView()
          callback.onCustomViewHidden()
        }
      }
    fullscreen = Fullscreen(view, onBack, activity.requestedOrientation)
    (activity.window.decorView as ViewGroup).addView(
      view,
      ViewGroup.LayoutParams(
        ViewGroup.LayoutParams.MATCH_PARENT,
        ViewGroup.LayoutParams.MATCH_PARENT,
      ),
    )
    // With the activity, or Tauri's own callback comes first once you leave the app and return.
    activity.onBackPressedDispatcher.addCallback(activity, onBack)
    systemBars.systemBarsBehavior =
      WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
    systemBars.hide(WindowInsetsCompat.Type.systemBars())
    // On a tablet, turning the screen can move the page to the other pane, which reloads the video.
    if (activity.resources.configuration.smallestScreenWidthDp < TWO_PAGES_MIN_HEIGHT_DP) {
      activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
    }
  }

  override fun onHideCustomView() {
    val shown = fullscreen ?: return
    fullscreen = null
    shown.onBack.remove()
    (activity.window.decorView as ViewGroup).removeView(shown.view)
    systemBars.show(WindowInsetsCompat.Type.systemBars())
    activity.requestedOrientation = shown.orientationBefore
  }

  override fun onPermissionRequest(request: PermissionRequest) = tauri.onPermissionRequest(request)

  override fun getDefaultVideoPoster(): Bitmap = tauri.defaultVideoPoster

  override fun onJsAlert(view: WebView, url: String, message: String, result: JsResult) =
    tauri.onJsAlert(view, url, message, result)

  override fun onJsConfirm(view: WebView, url: String, message: String, result: JsResult) =
    tauri.onJsConfirm(view, url, message, result)

  override fun onJsPrompt(
    view: WebView,
    url: String,
    message: String,
    defaultValue: String,
    result: JsPromptResult,
  ) = tauri.onJsPrompt(view, url, message, defaultValue, result)

  override fun onGeolocationPermissionsShowPrompt(
    origin: String,
    callback: GeolocationPermissions.Callback,
  ) = tauri.onGeolocationPermissionsShowPrompt(origin, callback)

  override fun onShowFileChooser(
    webView: WebView,
    filePathCallback: ValueCallback<Array<Uri?>?>,
    fileChooserParams: FileChooserParams,
  ) = tauri.onShowFileChooser(webView, filePathCallback, fileChooserParams)

  override fun onConsoleMessage(consoleMessage: ConsoleMessage) =
    tauri.onConsoleMessage(consoleMessage)

  override fun onReceivedTitle(view: WebView, title: String) = tauri.onReceivedTitle(view, title)
}
