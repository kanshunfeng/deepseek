package com.example.voice_player

import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private companion object {
        const val CHANNEL = "voice_player/audio"

        /** 播放音量 50% */
        const val PLAYBACK_VOLUME = 0.5f
    }

    private var player: MediaPlayer? = null
    private var channel: MethodChannel? = null
    private var completed = false
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "play" -> {
                    try {
                        startFromBeginning()
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("PLAY_FAILED", e.message ?: "无法播放音频", null)
                    }
                }
                "pause" -> {
                    try {
                        val mp = player
                        if (mp != null && mp.isPlaying) {
                            mp.pause()
                        }
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("PAUSE_FAILED", e.message ?: "暂停失败", null)
                    }
                }
                "resume" -> {
                    try {
                        resumeOrRestart()
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("RESUME_FAILED", e.message ?: "恢复播放失败", null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** 从头开始播放：释放旧实例，重新加载 res/raw/voice.mp3，音量设为 50%。 */
    private fun startFromBeginning() {
        releasePlayer()
        val mp = MediaPlayer.create(this, R.raw.voice)
            ?: throw IllegalStateException("无法加载内置音频")
        mp.setVolume(PLAYBACK_VOLUME, PLAYBACK_VOLUME)
        mp.setOnCompletionListener {
            completed = true
            mainHandler.post {
                channel?.invokeMethod("onCompleted", null)
            }
        }
        completed = false
        player = mp
        mp.start()
    }

    private fun resumeOrRestart() {
        val mp = player
        if (mp == null) {
            startFromBeginning()
            return
        }
        if (completed) {
            mp.seekTo(0)
            completed = false
        }
        if (!mp.isPlaying) {
            mp.start()
        }
    }

    private fun releasePlayer() {
        player?.let { mp ->
            try {
                mp.setOnCompletionListener(null)
                if (mp.isPlaying) {
                    mp.stop()
                }
            } catch (_: IllegalStateException) {
                // 已经处于结束状态，忽略
            }
            mp.release()
        }
        player = null
        completed = false
    }

    override fun onDestroy() {
        releasePlayer()
        channel?.setMethodCallHandler(null)
        channel = null
        super.onDestroy()
    }
}
