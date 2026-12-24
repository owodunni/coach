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

/** `ClockNotification` in `src/elm.d.ts`, with a tone for each cue. */
@InvokeArg
class ShownClock {
  lateinit var kind: String
  var title = ""
  var detail = ""
  var readings: List<Reading> = emptyList()
  var cues: List<Cue> = emptyList()
  var endsAt = 0L

  val isTicking: Boolean
    get() = kind == "ticking"
}

@InvokeArg
class Reading {
  var from = 0L
  var title = ""
  var detail = ""
  var zero = 0L
  var countsDown = false
}

@InvokeArg
class Cue {
  var at = 0L
  var hertz = 0.0
  var seconds = 0.0
}

@InvokeArg
class Listener {
  lateinit var presses: Channel
}

/**
 * What the web app asks of the phone, through `src-tauri/src/clock.rs`. `src/Clock/Phone.tla` models
 * the order it can happen in: change it with this.
 */
@TauriPlugin
class ClockPlugin(created: Activity) : Plugin(created) {
  /** Android can recreate the screen, and the plugin stays. Nothing while the app is closed. */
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
    keepOn(screen, clock.isTicking)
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
    val screen = screen ?: return invoke.reject("The app is closed.")
    val tone = invoke.parseArgs(Cue::class.java)
    Speaker.of(screen).play(tone.hertz, tone.seconds)
    invoke.resolve()
  }

  override fun onResume(activity: AppCompatActivity) {
    screen = activity
    // Android shows it only once you allowed it, which you may just have done.
    ClockService.showAgain()
  }

  override fun onDestroy(activity: AppCompatActivity) {
    if (activity === screen) {
      screen = null
      ClockService.stop()
    }
  }

  private fun keepOn(screen: Activity, isOn: Boolean) {
    if (isOn) {
      screen.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    } else {
      screen.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
  }

  /** The clock runs without it too, only unseen. Android stops asking after the second no. */
  private fun askToNotify(screen: Activity) {
    if (hasAskedToNotify || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
    hasAskedToNotify = true
    val permission = Manifest.permission.POST_NOTIFICATIONS
    if (screen.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) {
      screen.requestPermissions(arrayOf(permission), 0)
    }
  }
}
