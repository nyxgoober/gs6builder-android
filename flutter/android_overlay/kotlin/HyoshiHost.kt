package us.crafties.hyoshi

import android.app.Activity
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.system.Os
import com.chaquo.python.Python
import com.chaquo.python.android.AndroidPlatform
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.function.Consumer

/**
 * The Android side of the Python bridge (lib/bridge/channel_host.dart).
 *
 * Runs `hyoshi.android` in-process through Chaquopy and carries the same JSON lines as the
 * desktop pipe: `call` takes a request line and returns the reply line, progress events go to
 * the event channel. It also does the two things only Android can: preparing the packaged
 * ffmpeg and base bundles, and writing results to Downloads or a folder the user picked.
 */
class HyoshiHost(activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val ctx: Context = activity.applicationContext
    private val main = Handler(Looper.getMainLooper())

    // Python calls run strictly one at a time, in order; file copies must not queue behind a compile.
    private val python: ExecutorService = Executors.newSingleThreadExecutor()
    private val files: ExecutorService = Executors.newSingleThreadExecutor()

    @Volatile private var events: EventChannel.EventSink? = null
    private val module by lazy { Python.getInstance().getModule("hyoshi.android") }

    init {
        installCrashDump()
        MethodChannel(messenger, "us.crafties.hyoshi/host").setMethodCallHandler(this)
        EventChannel(messenger, "us.crafties.hyoshi/progress").setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) { events = sink }
    override fun onCancel(arguments: Any?) { events = null }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> run(python, result) { start(); null }
            "call" -> run(python, result) { module.callAttr("handle", call.arguments as String).toString() }
            "saveOutput" -> run(files, result) { saveOutput(File(call.argument<String>("path")!!), call.argument<String>("folder") ?: "") }
            "grantFolder" -> run(files, result) { grantTree(Uri.parse(call.argument<String>("folder")!!), call.argument<String>("previous") ?: ""); null }
            "releaseFolder" -> run(files, result) { releaseTree(call.argument<String>("folder") ?: ""); null }
            else -> result.notImplemented()
        }
    }

    private fun run(executor: ExecutorService, result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val value = block()
                main.post { result.success(value) }
            } catch (e: Throwable) {
                main.post { result.error(e.javaClass.simpleName, e.message ?: e.toString(), null) }
            }
        }
    }

    // ---- startup -----------------------------------------------------------------------------

    /** Extract the base bundles once, link ffmpeg, start Python and run `Service.init`. */
    private fun start() {
        if (!Python.isStarted()) Python.start(AndroidPlatform(ctx))

        val bases = File(ctx.filesDir, "bases")
        val stamp = File(bases, ".complete")
        if (!stamp.exists()) {
            bases.mkdirs()
            for (name in ctx.assets.list("bases").orEmpty()) {
                ctx.assets.open("bases/$name").use { i -> File(bases, name).outputStream().use { o -> i.copyTo(o) } }
            }
            stamp.writeText("ok")
        }
        val layout = FfmpegBinaries.ensureInstalled(ctx)
        check(File(layout.ffmpegPath).exists()) { "libffmpeg_bin.so is missing from the APK (see flutter/android_overlay/README.md)" }
        // Must be set before Python starts any ffmpeg subprocess, so they inherit it.
        Os.setenv("LD_LIBRARY_PATH", layout.libDir, true)

        module.callAttr("set_sink", Consumer<String> { line -> main.post { events?.success(line) } })
        val request = JSONObject()
            .put("id", 0)
            .put("method", "init")
            .put("params", JSONArray().put(layout.ffmpegPath).put(bases.absolutePath).put(ctx.filesDir.absolutePath))
        val reply = JSONObject(module.callAttr("handle", request.toString()).toString())
        reply.optJSONObject("error")?.let { error(it.optString("message", "the Python core failed to start")) }
    }

    // ---- saving results ----------------------------------------------------------------------

    /**
     * Save into the folder the user picked ([treeUri], a storage-framework tree URI), or into
     * Downloads/GS6Charts when none is set. If the picked folder can no longer be written
     * (permission revoked, folder deleted, card removed) it falls back to Downloads and says so.
     */
    private fun saveOutput(src: File, treeUri: String): String {
        if (treeUri.isBlank()) return saveToDownloads(src)
        return try {
            saveToTree(src, Uri.parse(treeUri))
        } catch (e: Exception) {
            saveToDownloads(src) + " (couldn't write to ${describeFolder(treeUri)}: ${e.message ?: e.javaClass.simpleName})"
        }
    }

    private fun saveToDownloads(src: File): String {
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, src.name)
            put(MediaStore.Downloads.MIME_TYPE, "application/octet-stream")
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/GS6Charts")
        }
        val uri = ctx.contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)!!
        ctx.contentResolver.openOutputStream(uri)!!.use { o -> src.inputStream().use { it.copyTo(o) } }
        return "Downloads/GS6Charts/${src.name}"
    }

    private fun saveToTree(src: File, tree: Uri): String {
        val parent = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
        val doc = DocumentsContract.createDocument(ctx.contentResolver, parent, "application/octet-stream", src.name)
            ?: error("the folder refused the new file")
        ctx.contentResolver.openOutputStream(doc)!!.use { o -> src.inputStream().use { it.copyTo(o) } }
        return describeFolder(tree.toString()) + "/" + src.name
    }

    private val treeFlags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION

    /** Keep access to a freshly picked folder across restarts, and drop the previous one. */
    private fun grantTree(uri: Uri, previous: String) {
        ctx.contentResolver.takePersistableUriPermission(uri, treeFlags)
        if (previous.isNotBlank() && previous != uri.toString()) releaseTree(previous)
    }

    private fun releaseTree(treeUri: String) {
        if (treeUri.isBlank()) return
        runCatching { ctx.contentResolver.releasePersistableUriPermission(Uri.parse(treeUri), treeFlags) }
    }

    private fun describeFolder(treeUri: String): String = runCatching {
        val id = DocumentsContract.getTreeDocumentId(Uri.parse(treeUri))   // e.g. "primary:Music/Charts"
        val vol = id.substringBefore(':')
        val path = id.substringAfter(':', "")
        when {
            ':' !in id -> id
            vol == "primary" -> path.ifEmpty { "Internal storage" }
            path.isEmpty() -> vol
            else -> "$vol/$path"
        }
    }.getOrDefault("Custom folder")

    // ---- debugging aid -----------------------------------------------------------------------

    /**
     * The default crash handler's output can't be read from another shell on the author's
     * device, so the latest crash is also written to the app's external files folder:
     * Android/data/<package>/files/hyoshi-crash.log.
     */
    private fun installCrashDump() {
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, e ->
            runCatching {
                // Null when external storage is unavailable.
                ctx.getExternalFilesDir(null)?.let { dir ->
                    File(dir, "hyoshi-crash.log").writeText("${thread.name}\n${e.stackTraceToString()}")
                }
            }
            previous?.uncaughtException(thread, e)
        }
    }
}
