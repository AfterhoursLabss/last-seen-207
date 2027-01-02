package space.afterhourslabs.lastseen207

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var sounds: SoundBoard? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        sounds = SoundBoard(applicationContext, messenger)
        MethodChannel(messenger, "space.afterhourslabs.lastseen207/phone")
            .setMethodCallHandler { call, result ->
                if (call.method == "keepAwake") {
                    keepAwake(call.arguments == true)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        sounds?.release()
        sounds = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onPause() {
        sounds?.pause()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        sounds?.resume()
    }

    /** Keeps the screen on, for example during a call. */
    private fun keepAwake(isOn: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (isOn) window.addFlags(flag) else window.clearFlags(flag)
    }
}
