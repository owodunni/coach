package com.owodunni.coach

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import app.tauri.plugin.Channel
import app.tauri.plugin.JSObject

/**
 * Keeps the clock going when the app is not on the screen, or the phone is locked: Android slows
 * down the web app then, but not a service that shows a notification.
 *
 * It only follows the clock of the web app. A press on the notification goes there first, and comes
 * back as the clock to show.
 */
class ClockService : Service() {
  private val handler = Handler(Looper.getMainLooper())
  private val speaker by lazy { Speaker.of(this) }
  private val notifications by lazy { getSystemService(NotificationManager::class.java) }
  private val wakeLock by lazy {
    getSystemService(PowerManager::class.java)
      .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "coach:clock")
      .apply { setReferenceCounted(false) }
  }
  private var shown: ShownClock? = null
  private var shownReading: Reading? = null
  private var cuesPlayedUntil = 0L

  override fun onBind(intent: Intent?): IBinder? = null

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    val press = intent?.action
    if (press == null) {
      follow()
    } else {
      presses?.send(JSObject().put("press", press).put("at", System.currentTimeMillis()))
      if (clock == null) stopSelf()
    }
    return START_NOT_STICKY
  }

  override fun onDestroy() {
    handler.removeCallbacksAndMessages(null)
    wakeLock.release()
    if (running === this) running = null
  }

  private fun follow() {
    handler.removeCallbacksAndMessages(null)
    val now = System.currentTimeMillis()
    // The web app has seen the time pass too, so nobody else plays these.
    playCuesUntil(now)
    val next = clock ?: return finish()
    shown = next
    shownReading = null
    if (next.isTicking) {
      wakeLock.acquire(next.endsAt - now + LONGEST_TONE_MILLIS)
      speaker.resumeMusic()
      tick()
    } else {
      wakeLock.release()
      speaker.pauseMusic()
      enterForeground()
    }
  }

  private fun tick() {
    val clock = shown ?: return
    val now = System.currentTimeMillis()
    playCuesUntil(now)
    if (now >= clock.endsAt) {
      ClockService.clock = null
      return finish()
    }
    val reading = clock.readings.lastOrNull { it.from <= now } ?: clock.readings.first()
    if (reading !== shownReading) {
      shownReading = reading
      enterForeground()
    }
    val next = (clock.cues.map { it.at } + clock.readings.map { it.from }).filter { it > now }
    handler.postDelayed(::tick, minOf(next.minOrNull() ?: clock.endsAt, clock.endsAt) - now)
  }

  /** Only the last, when several are due at once. */
  private fun playCuesUntil(now: Long) {
    shown?.cues?.lastOrNull { it.at in cuesPlayedUntil + 1..now }
      ?.let { speaker.play(it.hertz, it.seconds) }
    cuesPlayedUntil = now
  }

  /** Without the service, Android could silence the last cue halfway. */
  private fun finish() {
    shown = null
    speaker.resumeMusic()
    handler.postDelayed({
      running = null
      stopSelf()
    }, speaker.millisLeft())
  }

  private fun enterForeground() {
    val type =
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
      } else {
        0
      }
    ServiceCompat.startForeground(this, NOTIFICATION, notification(), type)
  }

  private fun notification(): Notification {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      // Low, so that it makes no sound of its own.
      notifications.createNotificationChannel(
        NotificationChannel(CHANNEL, "Clock", NotificationManager.IMPORTANCE_LOW)
      )
    }
    val reading = shownReading
    val detail = reading?.detail ?: shown?.detail
    val builder = NotificationCompat.Builder(this, CHANNEL)
      .setSmallIcon(R.drawable.ic_clock)
      .setContentTitle(reading?.title ?: shown?.title)
      .setContentText(detail)
      // Unfolds to all the sets of a long round.
      .setStyle(NotificationCompat.BigTextStyle().bigText(detail))
      .setContentIntent(openApp())
      .setCategory(NotificationCompat.CATEGORY_STOPWATCH)
      .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
      .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
      .setOngoing(true)
      .setOnlyAlertOnce(true)
      .setShowWhen(reading != null)
    if (reading == null) {
      builder.addAction(0, "Resume", press("resume"))
    } else {
      builder
        .setUsesChronometer(true)
        .setChronometerCountDown(reading.countsDown)
        .setWhen(reading.zero)
        .addAction(0, "Pause", press("pause"))
    }
    return builder.build()
  }

  private fun openApp(): PendingIntent? =
    packageManager.getLaunchIntentForPackage(packageName)
      ?.let { PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE) }

  private fun press(name: String): PendingIntent =
    PendingIntent.getService(
      this,
      0,
      Intent(this, ClockService::class.java).setAction(name),
      PendingIntent.FLAG_IMMUTABLE
    )

  /** All on the main thread, where Tauri runs its commands and Android its services. */
  companion object {
    private const val CHANNEL = "clock"
    private const val NOTIFICATION = 1
    private const val LONGEST_TONE_MILLIS = 5_000L

    var presses: Channel? = null
    private var clock: ShownClock? = null
    private var running: ClockService? = null

    fun show(context: Context, next: ShownClock) {
      clock = next
      running?.follow()
        // Not startForegroundService: that ends the app when the clock stops before the service
        // has started. A clock only starts while the app is on the screen, so this may.
        ?: context.startService(Intent(context, ClockService::class.java))
    }

    fun stop() {
      clock = null
      running?.follow()
    }

    fun showAgain() {
      running?.takeIf { it.shown != null }?.enterForeground()
    }
  }

  override fun onCreate() {
    running = this
  }
}
