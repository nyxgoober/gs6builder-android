package us.crafties.hyoshi

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** Replaces the generated MainActivity (flutter/android_overlay/apply.py copies it in). */
class MainActivity : FlutterActivity() {
    private var host: HyoshiHost? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        host = HyoshiHost(this, flutterEngine.dartExecutor.binaryMessenger)
    }
}
