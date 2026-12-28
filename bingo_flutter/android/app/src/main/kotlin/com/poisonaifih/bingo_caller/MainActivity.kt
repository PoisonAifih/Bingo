package com.poisonaifih.bingo_caller

import android.content.Intent
import android.net.ConnectivityManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bingo/updates")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "info" -> result.success(updateInfo())
                        "install" -> {
                            install(File(call.arguments as String))
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("update", error.message, null)
                }
            }
    }

    private fun updateInfo(): Map<String, Any?> = mapOf(
        "version" to packageManager.getPackageInfo(packageName, 0).versionName,
        "metered" to getSystemService(ConnectivityManager::class.java).isActiveNetworkMetered,
        "folder" to File(cacheDir, "updates").path,
    )

    // Opens Android's own installer, which asks the user to confirm and only
    // accepts a file signed with the same key as this app.
    private fun install(apk: File) {
        val uri = FileProvider.getUriForFile(this, "$packageName.updates", apk)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
    }
}
