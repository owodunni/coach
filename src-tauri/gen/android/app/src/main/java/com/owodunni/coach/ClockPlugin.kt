package com.owodunni.coach

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import android.view.WindowManager
import androidx.appcompat.app.AppCompatActivity
import app.tauri.annotation.Command
import app.tauri.annotation.InvokeArg
import app.tauri.annotation.TauriPlugin
import app.tauri.plugin.Channel
import app.tauri.plugin.Invoke
import app.tauri.plugin.Plugin

/** Without an end while it is paused, at the time that its one reading has at `from`. */
@InvokeArg
class ShownClock {
  var readings: List<Reading> = emptyList()
  var cues: List<Cue> = emptyList()
  var endsAt: Long? = null
}

@InvokeArg
class Reading {
  var from = 0L
  var phase = ""
  var title = ""
  var detail = ""
  var zero = 0L
  var countsDown = false
  var roundToEnd: RoundToEnd? = null
}

@InvokeArg
class RoundToEnd {
  var number = 0
  var label = ""
}

@InvokeArg
class Cue {
  var at = 0L
  lateinit var tone: Tone
}

@InvokeArg
class Tone {
  var hertz = 0.0
  var seconds = 0.0
}

@InvokeArg
class Listener {
  lateinit var presses: Channel
}

/** `src/Clock/phone.ts` calls this. `Phone.tla` beside it models the order: change it with this. */
@TauriPlugin
class ClockPlugin(created: Activity) : Plugin(created) {
  /** Null while the app is closed. Android can recreate the screen under the same plugin. */
  private var screen: Activity? = created
  private var hasAskedToNotify = false

  @Command
  fun listen(invoke: Invoke) {
    ClockService.presses = invoke.parseArgs(Listener::class.java).presses
    invoke.resolve()
  }

  @Command
  fun show(invoke: Invoke) {
    val screen = screen ?: return invoke.reject("The app is closed.")
    val clock = invoke.parseArgs(ShownClock::class.java)
    keepOn(screen, clock.endsAt != null)
    askToNotify(screen)
    ClockService.show(screen.applicationContext, clock)
    invoke.resolve()
  }

  @Command
  fun stop(invoke: Invoke) {
    screen?.let { keepOn(it, false) }
    ClockService.stop()
    invoke.resolve()
  }

  @Command
  fun play(invoke: Invoke) {
    ClockService.play(invoke.parseArgs(Tone::class.java))
    invoke.resolve()
  }

  override fun onResume(activity: AppCompatActivity) {
    screen = activity
    // You may just have allowed it, and Android does not show an earlier one.
    ClockService.showAgain()
  }

  override fun onDestroy(activity: AppCompatActivity) {
    if (activity === screen) {
      screen = null
      ClockService.stop()
    }
  }

  private fun keepOn(screen: Activity, isOn: Boolean) {
    val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
    screen.window.setFlags(if (isOn) flag else 0, flag)
  }

  private fun askToNotify(screen: Activity) {
    if (hasAskedToNotify || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
    hasAskedToNotify = true
    val permission = Manifest.permission.POST_NOTIFICATIONS
    if (screen.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) {
      screen.requestPermissions(arrayOf(permission), 0)
    }
  }
}
