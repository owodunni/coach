package com.owodunni.coach

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioManager.OnAudioFocusChangeListener
import android.media.AudioTrack
import android.os.Handler
import android.os.Looper
import android.util.Log
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.sin

/**
 * Android asks any music player to be quieter or to pause while we have the audio focus. If you
 * start other music meanwhile, we lose it and leave that player alone.
 */
@Suppress("DEPRECATION") // AudioFocusRequest needs Android 8, and does the same.
class Speaker(private val audio: AudioManager) {
  private val handler = Handler(Looper.getMainLooper())
  private var focus = AudioManager.AUDIOFOCUS_NONE

  private val listener = OnAudioFocusChangeListener { change ->
    if (change == AudioManager.AUDIOFOCUS_LOSS) focus = AudioManager.AUDIOFOCUS_NONE
  }

  fun play(tone: Tone) {
    if (focus != AudioManager.AUDIOFOCUS_GAIN_TRANSIENT) {
      ask(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
    }
    val millis = (tone.seconds * 1000).toLong()
    try {
      val track = beep(tone)
      handler.postDelayed({ track.release() }, millis + SPARE_MILLIS)
      track.play()
    } catch (error: RuntimeException) {
      // Android has only so many tracks.
      Log.w("Speaker", "Could not play a cue", error)
    }
    handler.removeCallbacks(restoreMusic)
    handler.postDelayed(restoreMusic, millis + BETWEEN_CUES_MILLIS)
  }

  fun pauseMusic() {
    handler.removeCallbacks(restoreMusic)
    ask(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
  }

  fun resumeMusic() {
    if (focus == AudioManager.AUDIOFOCUS_GAIN_TRANSIENT) giveBack()
  }

  private val restoreMusic = Runnable {
    if (focus == AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK) giveBack()
  }

  private fun ask(wanted: Int) {
    if (focus == wanted) return
    val answer = audio.requestAudioFocus(listener, AudioManager.STREAM_MUSIC, wanted)
    if (answer == AudioManager.AUDIOFOCUS_REQUEST_GRANTED) focus = wanted
  }

  private fun giveBack() {
    focus = AudioManager.AUDIOFOCUS_NONE
    audio.abandonAudioFocus(listener)
  }

  private fun beep(tone: Tone): AudioTrack {
    val samples = samplesOf(tone)
    return AudioTrack.Builder()
      .setAudioAttributes(
        AudioAttributes.Builder()
          // With the music, so that it sounds in your headphones and with the ringer off.
          .setUsage(AudioAttributes.USAGE_MEDIA)
          .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
          .build()
      )
      .setAudioFormat(
        AudioFormat.Builder()
          .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
          .setSampleRate(SAMPLES_PER_SECOND)
          .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
          .build()
      )
      .setTransferMode(AudioTrack.MODE_STATIC)
      .setBufferSizeInBytes(samples.size * Short.SIZE_BYTES)
      .build()
      .apply { write(samples, 0, samples.size) }
  }

  companion object {
    private const val SAMPLES_PER_SECOND = 44_100
    private const val VOLUME = 0.8
    private const val FADE_SAMPLES = SAMPLES_PER_SECOND / 20
    private const val SPARE_MILLIS = 500L

    /** The countdown beeps every second. */
    private const val BETWEEN_CUES_MILLIS = 1_000L

    /** Fading out avoids a click when the tone stops. */
    private fun samplesOf(tone: Tone): ShortArray {
      val count = (tone.seconds * SAMPLES_PER_SECOND).toInt()
      return ShortArray(count) { index ->
        val fade = min(1.0, (count - index).toDouble() / FADE_SAMPLES)
        val wave = sin(2 * PI * tone.hertz * index / SAMPLES_PER_SECOND)
        (wave * fade * VOLUME * Short.MAX_VALUE).toInt().toShort()
      }
    }
  }
}
