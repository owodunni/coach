package com.owodunni.coach

import android.os.Build
import android.view.Window
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat

/** Android's status and navigation bars. A video can fill the screen over the clock, so each says when it is done. */
class SystemBars(window: Window) {
  private val controller = WindowCompat.getInsetsController(window, window.decorView)

  var areHiddenByClock = false
    set(value) {
      field = value
      update()
    }

  var areHiddenByVideo = false
    set(value) {
      field = value
      update()
    }

  fun wear(dark: Boolean) {
    controller.isAppearanceLightStatusBars = !dark
    // An older navigation bar is painted for the phone's own mode, and its icons have to suit that.
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      controller.isAppearanceLightNavigationBars = !dark
    }
  }

  private fun update() {
    controller.systemBarsBehavior =
      if (areHiddenByVideo) {
        WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
      } else {
        // The other one would take the first swipe back from the clock to show the bars.
        WindowInsetsControllerCompat.BEHAVIOR_DEFAULT
      }
    if (areHiddenByClock || areHiddenByVideo) {
      controller.hide(WindowInsetsCompat.Type.systemBars())
    } else {
      controller.show(WindowInsetsCompat.Type.systemBars())
    }
  }
}
