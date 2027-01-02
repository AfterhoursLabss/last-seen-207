package space.afterhourslabs.lastseen207

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

/** Plays the short sounds of the app, and one loop at a time. */
class SoundBoard(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "space.afterhourslabs.lastseen207/sounds")
    private val pool = SoundPool.Builder()
        .setMaxStreams(4)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        )
        .build()

    /** The sounds that can be played, by name. */
    private val ready = mutableMapOf<String, Int>()
    private val loading = mutableMapOf<Int, String>()

    /** The loop that should be playing, also while its file is still loading. */
    private var wanted: String? = null
    private var stream = 0

    init {
        channel.setMethodCallHandler(this)
        pool.setOnLoadCompleteListener { _, id, status ->
            val name = loading.remove(id)
            if (name != null && status == 0) {
                ready[name] = id
                if (name == wanted) startLoop(name)
            }
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "load" -> {
                call.arguments<Map<String, String>>()?.forEach { (name, asset) -> load(name, asset) }
                result.success(null)
            }
            "play" -> {
                ready[call.arguments<String>()]?.let { pool.play(it, 1f, 1f, 1, 0, 1f) }
                result.success(null)
            }
            "loop" -> {
                stopLoop()
                call.arguments<String>()?.let {
                    wanted = it
                    startLoop(it)
                }
                result.success(null)
            }
            "stop" -> {
                stopLoop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun load(name: String, asset: String) {
        if (name in ready) return
        val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
        try {
            context.assets.openFd(key).use { loading[pool.load(it, 1)] = name }
        } catch (_: IOException) {
            // The app goes on without this sound.
        }
    }

    private fun startLoop(name: String) {
        val id = ready[name] ?: return
        stream = pool.play(id, 1f, 1f, 2, -1, 1f)
    }

    private fun stopLoop() {
        wanted = null
        if (stream != 0) pool.stop(stream)
        stream = 0
    }

    /** Nothing may sound while the app is in the background. */
    fun pause() = pool.autoPause()

    /** Goes on with the loop that was playing. */
    fun resume() = pool.autoResume()

    fun release() {
        channel.setMethodCallHandler(null)
        pool.release()
    }
}
