package com.owodunni.coach

import android.os.Build
import android.view.Window
import androidx.core.view.WindowCompat

/** Android's status and navigation bars. */
class SystemBars(window: Window) {
  private val controller = WindowCompat.getInsetsController(window, window.decorView)

  fun wear(dark: Boolean) {
    controller.isAppearanceLightStatusBars = !dark
    // An older navigation bar is painted for the phone's own mode, and its icons have to suit that.
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      controller.isAppearanceLightNavigationBars = !dark
    }
  }
}
