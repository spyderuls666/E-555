package com.mycompany.e555manual

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.net.Uri
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var permissionResult: MethodChannel.Result? = null
    private val permissionRequest = 5551

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        try { ClosingReminder.restore(this) } catch (e: Exception) { Log.e("E555Reminder", "Restore failed", e) }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "e555/closing_reminder").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "status" -> {
                        ClosingReminder.restore(this)
                        result.success(ClosingReminder.status(this))
                    }
                    "configure" -> result.success(ClosingReminder.configure(this,
                        call.argument<Boolean>("enabled") ?: false,
                        call.argument<Int>("hour") ?: 22, call.argument<Int>("minute") ?: 0))
                    "requestPermission" -> {
                        if (ClosingReminder.allowed(this)) result.success(true)
                        else if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                            if (permissionResult != null) result.error("BUSY", "Permintaan sedang diproses", null)
                            else {
                                permissionResult = result
                                try { requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), permissionRequest) }
                                catch (e: Exception) { permissionResult = null; throw e }
                            }
                        } else result.success(false)
                    }
                    "test" -> result.success(ClosingReminder.deliver(this, test = true))
                    "openExactSettings" -> {
                        if (Build.VERSION.SDK_INT >= 31 && !ClosingReminder.exactAllowed(this)) {
                            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                Uri.parse("package:$packageName"))
                            startActivity(intent)
                        }
                        result.success(null)
                    }
                    "openSettings" -> {
                        startActivity(if (Build.VERSION.SDK_INT >= 26)
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) { result.error("REMINDER", e.message ?: "Peringatan gagal", null) }
        }
    }
    override fun onResume() {
        super.onResume()
        try { ClosingReminder.restore(this) } catch (e: Exception) { Log.e("E555Reminder", "Restore failed", e) }
    }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequest) {
            val pending = permissionResult
            permissionResult = null
            pending?.success(ClosingReminder.allowed(this))
        }
    }
}
