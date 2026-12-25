package com.owodunni.coach

import android.os.Bundle
import android.webkit.WebView
import androidx.activity.enableEdgeToEdge

class MainActivity : TauriActivity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    enableEdgeToEdge()
    super.onCreate(savedInstanceState)
  }

  override fun onWebViewCreate(webView: WebView) {
    // Tauri sets its own client right after this call, and would replace ours.
    webView.post {
      webView.webChromeClient =
        FullscreenChromeClient(this, RustWebChromeClient(this, (webView as RustWebView).id))
    }
  }
}
