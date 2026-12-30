package com.owodunni.coach

import android.app.Activity
import app.tauri.annotation.Command
import app.tauri.annotation.InvokeArg
import app.tauri.annotation.TauriPlugin
import app.tauri.plugin.Invoke
import app.tauri.plugin.Plugin
import app.tauri.plugin.PluginManager

@InvokeArg
class Worn {
  var dark = false
}

@InvokeArg
class BehindClock {
  var hidden = false
}

/** `src/Settings/wear.ts` and `src/Clock/phone.ts` call this. */
@TauriPlugin
class BarsPlugin(created: Activity) : Plugin(created) {
  /** Of the screen that is open now: Android can recreate it under the same plugin. */
  private val bars
    get() = (PluginManager.activity as? MainActivity)?.systemBars

  @Command
  fun wear(invoke: Invoke) {
    bars?.wear(invoke.parseArgs(Worn::class.java).dark)
    invoke.resolve()
  }

  @Command
  fun hide(invoke: Invoke) {
    bars?.areHiddenByClock = invoke.parseArgs(BehindClock::class.java).hidden
    invoke.resolve()
  }
}
