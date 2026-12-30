package com.owodunni.coach

import android.app.Notification
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioManager
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.text.format.DateUtils
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
import app.tauri.plugin.Channel
import app.tauri.plugin.JSObject
import kotlin.math.abs

/**
 * Goes on while Android slows down the web app in the background. A press goes to the web app
 * first, and comes back as the clock to show.
 */
class ClockService : Service() {
  private val handler = Handler(Looper.getMainLooper())
  private val speaker by lazy { Speaker(getSystemService(AudioManager::class.java)) }
  private val wakeLock by lazy {
    getSystemService(PowerManager::class.java)
      .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "coach:clock")
      .apply { setReferenceCounted(false) }
  }
  private var shown: ShownClock? = null
  private var shownReading: Reading? = null
  private var cuesPlayedUntil = 0L

  override fun onBind(intent: Intent?): IBinder? = null

  override fun onCreate() {
    running = this
    NotificationManagerCompat.from(this).createNotificationChannel(
      // By default, Android keeps anything less important off the lock screen.
      NotificationChannelCompat.Builder(CHANNEL, NotificationManagerCompat.IMPORTANCE_DEFAULT)
        .setName("Clock")
        .setSound(null, null)
        .setVibrationEnabled(false)
        .build()
    )
    NotificationManagerCompat.from(this).deleteNotificationChannel(CHANNEL_OFF_THE_LOCK_SCREEN)
  }

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    intent?.action?.let { press ->
      val message = JSObject().put("press", press).put("at", System.currentTimeMillis())
      if (intent.hasExtra(ROUND)) message.put(ROUND, intent.getIntExtra(ROUND, 0))
      presses?.send(message)
    }
    follow()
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
    // Due since the last tick. The web app leaves these to us.
    playCuesUntil(now)
    val next = clock ?: return finish()
    shown = next
    val endsAt = next.endsAt
    if (endsAt == null) {
      wakeLock.release()
      speaker.pauseMusic()
      show(next.readings.first())
    } else {
      wakeLock.acquire(endsAt - now + LONGEST_TONE_MILLIS)
      speaker.resumeMusic()
      tick(next, endsAt)
    }
  }

  private fun tick(clock: ShownClock, endsAt: Long) {
    val now = System.currentTimeMillis()
    playCuesUntil(now)
    if (now >= endsAt) {
      ClockService.clock = null
      return finish()
    }
    val reading = clock.readings.lastOrNull { it.from <= now } ?: clock.readings.first()
    if (reading !== shownReading) show(reading)
    val next = (clock.cues.map { it.at } + clock.readings.map { it.from } + endsAt).filter { it > now }
    handler.postDelayed({ tick(clock, endsAt) }, next.min() - now)
  }

  private fun playCuesUntil(now: Long) {
    shown?.cues?.lastOrNull { it.at in cuesPlayedUntil + 1..now }?.let { speaker.play(it.tone) }
    cuesPlayedUntil = now
  }

  /** Without the service, Android could silence the last cue halfway. */
  private fun finish() {
    shown = null
    shownReading = null
    speaker.resumeMusic()
    handler.postDelayed({
      running = null
      stopSelf()
    }, LONGEST_TONE_MILLIS)
  }

  private fun show(reading: Reading) {
    shownReading = reading
    ServiceCompat.startForeground(
      this,
      NOTIFICATION,
      notification(reading, isTicking = shown?.endsAt != null),
      ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
    )
  }

  private fun notification(reading: Reading, isTicking: Boolean): Notification {
    val colour = getColor(
      when (reading.phase) {
        "work" -> R.color.work
        "rest" -> R.color.rest
        // Also a phase that a newer web app may add.
        else -> R.color.get_ready
      }
    )
    val pauseOrResume = if (isTicking) press("Pause", "pause") else press("Resume", "resume")
    val roundDone = reading.roundToEnd?.let(::pressRoundDone)
    val content = { layout: Int ->
      RemoteViews(packageName, layout).apply {
        setInt(R.id.clock, "setBackgroundColor", colour)
        setTextViewText(R.id.title, reading.title)
        setTextViewText(R.id.detail, reading.detail)
        setViewVisibility(R.id.detail, if (reading.detail.isEmpty()) View.GONE else View.VISIBLE)
        setImageViewResource(
          R.id.pause_or_resume,
          if (isTicking) R.drawable.ic_pause else R.drawable.ic_resume
        )
        setContentDescription(R.id.pause_or_resume, pauseOrResume.title)
        setOnClickPendingIntent(R.id.pause_or_resume, pauseOrResume.actionIntent)
        showTime(reading, isTicking)
      }
    }
    return NotificationCompat.Builder(this, CHANNEL)
      .setSmallIcon(R.drawable.ic_clock)
      .setContentTitle(reading.title)
      .setContentText(reading.detail)
      .setStyle(NotificationCompat.DecoratedCustomViewStyle())
      .setCustomContentView(
        content(R.layout.clock_small).apply { roundDone?.let { makeRoomFor(it, reading) } }
      )
      .setCustomBigContentView(content(R.layout.clock_large))
      .setColor(colour)
      .setColorized(true)
      .setContentIntent(openApp())
      .setCategory(NotificationCompat.CATEGORY_STOPWATCH)
      .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
      .setOngoing(true)
      .setOnlyAlertOnce(true)
      .setShowWhen(false)
      .addAction(pauseOrResume)
      // After Pause, which then stays in its place when this comes and goes.
      .apply { roundDone?.let(::addAction) }
      .build()
  }

  /** Android shows its own buttons only when the notification is expanded. */
  private fun RemoteViews.makeRoomFor(roundDone: NotificationCompat.Action, reading: Reading) {
    setViewVisibility(R.id.round_done, View.VISIBLE)
    setContentDescription(R.id.round_done, roundDone.title)
    setOnClickPendingIntent(R.id.round_done, roundDone.actionIntent)
    setInt(R.id.title, "setMaxLines", 2)
    setTextViewText(R.id.title, reading.title.replaceFirst(" · ", "\n"))
    setViewVisibility(R.id.detail, View.GONE)
  }

  private fun RemoteViews.showTime(reading: Reading, isTicking: Boolean) {
    // The app rounds a countdown up, and a Chronometer rounds it down.
    val zero = if (reading.countsDown) reading.zero + 999 else reading.zero
    val sinceBoot = SystemClock.elapsedRealtime() - System.currentTimeMillis()
    setChronometerCountDown(R.id.time, reading.countsDown)
    setChronometer(R.id.time, zero + sinceBoot, null, isTicking)
    if (!isTicking) {
      setTextViewText(R.id.time, DateUtils.formatElapsedTime(abs(reading.from - zero) / 1000))
    }
  }

  private fun openApp(): PendingIntent? =
    packageManager.getLaunchIntentForPackage(packageName)
      ?.let { PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE) }

  private fun press(label: String, name: String): NotificationCompat.Action {
    val intent = Intent(this, ClockService::class.java).setAction(name)
    val press = PendingIntent.getService(this, 0, intent, PendingIntent.FLAG_IMMUTABLE)
    return NotificationCompat.Action(0, label, press)
  }

  /** Android tells intents apart by their request code, not by their extras. */
  private fun pressRoundDone(round: RoundToEnd): NotificationCompat.Action {
    val intent =
      Intent(this, ClockService::class.java).setAction("roundDone").putExtra(ROUND, round.number)
    val press =
      PendingIntent.getService(this, round.number, intent, PendingIntent.FLAG_IMMUTABLE)
    return NotificationCompat.Action(0, round.label, press)
  }

  /** All on the main thread, where Tauri runs its commands and Android its services. */
  companion object {
    // Android never lets an app make a channel more important, so this is a new one.
    private const val CHANNEL = "clock-on-lock-screen"
    private const val CHANNEL_OFF_THE_LOCK_SCREEN = "clock"
    private const val ROUND = "round"
    private const val NOTIFICATION = 1
    private const val LONGEST_TONE_MILLIS = 2_000L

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

    /** For a round that the athlete ends. The clock may have stopped just before it. */
    fun play(tone: Tone) {
      running?.speaker?.play(tone)
    }

    fun showAgain() {
      running?.run { shownReading?.let(::show) }
    }
  }
}
