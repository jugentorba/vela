package app.vela.vela

import android.app.PictureInPictureParams
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.os.Build
import android.util.Rational
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts the Flutter UI and bridges Android Picture-in-Picture.
 *
 * The Dart player reports whether a video is actively playing (and its aspect
 * ratio) through the `app.vela.vela/pip` channel. Pressing Home while playing
 * then enters PiP automatically, and the player's "More" sheet can request PiP
 * directly with `enter`. PiP mode changes are reported back as `pipChanged` so
 * the Flutter controls hide themselves inside the small window.
 */
class MainActivity : FlutterFragmentActivity() {
    private var channel: MethodChannel? = null
    private var playbackActive = false
    private var autoPipEnabled = true
    private var aspectWidth = 16
    private var aspectHeight = 9

    private val pipSupported: Boolean
        get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.vela.vela/pip").also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "isSupported" -> result.success(pipSupported)
                    "setPlaybackState" -> {
                        playbackActive = call.argument<Boolean>("active") ?: false
                        autoPipEnabled = call.argument<Boolean>("autoPip") ?: true
                        val w = call.argument<Int>("width") ?: 16
                        val h = call.argument<Int>("height") ?: 9
                        if (w > 0 && h > 0) {
                            aspectWidth = w
                            aspectHeight = h
                        }
                        result.success(null)
                    }
                    "enter" -> result.success(enterPip())
                    "isInPip" -> result.success(isInPictureInPictureMode)
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun enterPip(): Boolean {
        if (!pipSupported) return false
        return try {
            val params = PictureInPictureParams.Builder()
                .setAspectRatio(clampAspect(aspectWidth, aspectHeight))
                .build()
            enterPictureInPictureMode(params)
        } catch (_: Exception) {
            false
        }
    }

    /** Android PiP only accepts aspect ratios between ~0.42 and ~2.39. */
    private fun clampAspect(w: Int, h: Int): Rational {
        val safeW = if (w > 0) w else 16
        val safeH = if (h > 0) h else 9
        val ratio = safeW.toFloat() / safeH.toFloat()
        return when {
            ratio < 0.42f -> Rational(42, 100)
            ratio > 2.39f -> Rational(239, 100)
            else -> Rational(safeW, safeH)
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        // Home / app switcher while a video is playing: pop into PiP.
        if (playbackActive && autoPipEnabled && pipSupported && !isInPictureInPictureMode) {
            enterPip()
        }
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        channel?.invokeMethod("pipChanged", isInPictureInPictureMode)
    }
}
