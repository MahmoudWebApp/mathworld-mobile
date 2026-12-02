package com.mathworld.mathworld_mobile

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.media.AudioManager
import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.PI
import kotlin.math.sin
import kotlin.math.exp
import kotlin.math.min

class MainActivity : FlutterActivity() {
    private var celebrationTrack: AudioTrack? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mathsuper/celebration").setMethodCallHandler { call, result ->
            if (call.method != "play") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                playCelebration(call.argument<Boolean>("premium") == true)
                result.success(null)
            } catch (_: Exception) {
                releaseCelebration()
                result.success(null)
            }
        }
    }

    private fun releaseCelebration() {
        val track = celebrationTrack
        celebrationTrack = null
        if (track != null) {
            try { track.stop() } catch (_: Exception) {}
            track.release()
        }
    }

    private fun playCelebration(premium: Boolean) {
        releaseCelebration()
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL ||
            audio.getStreamVolume(AudioManager.STREAM_MUSIC) == 0) return
        val rate = 22050
        val notes = if (premium) doubleArrayOf(261.63, 392.0, 523.25, 659.25, 783.99, 1046.5)
            else doubleArrayOf(523.25, 659.25, 783.99, 1046.5)
        val gap = if (premium) 0.13 else 0.085
        val decay = if (premium) 0.62 else 0.25
        val duration = gap * (notes.size - 1) + decay
        val pcm = ShortArray((duration * rate).toInt()) { sample ->
            var value = 0.0
            val time = sample.toDouble() / rate
            notes.forEachIndexed { index, frequency ->
                val age = time - index * gap
                if (age >= 0 && age < decay) {
                    val envelope = min(age / 0.015, 1.0) * exp(-5.0 * age / decay)
                    value += (sin(2 * PI * frequency * age) + 0.18 * sin(4 * PI * frequency * age)) * envelope * 0.09
                }
            }
            (value.coerceIn(-1.0, 1.0) * Short.MAX_VALUE).toInt().toShort()
        }
        val track = AudioTrack.Builder()
            .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            .setAudioFormat(AudioFormat.Builder().setSampleRate(rate)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
            .setTransferMode(AudioTrack.MODE_STATIC)
            .setBufferSizeInBytes(pcm.size * 2)
            .build()
        celebrationTrack = track
        if (track.write(pcm, 0, pcm.size) != pcm.size) {
            releaseCelebration()
            return
        }
        track.play()
        android.os.Handler(mainLooper).postDelayed({
            if (celebrationTrack === track) releaseCelebration()
        }, (duration * 1000).toLong() + 100)
    }

    override fun onPause() {
        releaseCelebration()
        super.onPause()
    }

    override fun onDestroy() {
        releaseCelebration()
        super.onDestroy()
    }
}
