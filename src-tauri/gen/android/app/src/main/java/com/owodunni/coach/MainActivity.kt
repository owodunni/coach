package com.owodunni.coach

import android.content.pm.ActivityInfo
import android.os.Bundle
import android.webkit.WebView
import androidx.activity.enableEdgeToEdge

class MainActivity : TauriActivity() {
  val systemBars by lazy { SystemBars(window) }

  override fun onCreate(savedInstanceState: Bundle?) {
    enableEdgeToEdge()
    super.onCreate(savedInstanceState)
    // Android keeps the orientation of a video when it recreates the screen, but not the video.
    requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
  }

  override fun onWebViewCreate(webView: WebView) {
    // Tauri sets its own client right after this call, and would replace ours.
    webView.post {
      webView.webChromeClient =
        FullscreenChromeClient(this, RustWebChromeClient(this, (webView as RustWebView).id))
    }
  }
}
