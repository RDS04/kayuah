package com.kayuh.kayuh

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.view.Surface
import android.view.WindowManager
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val COMPASS_CHANNEL = "com.kayuh.kayuh/compass"
        private const val NOTIF_CHANNEL = "com.kayuh.kayuh/notification"
        private const val TRACKING_CHANNEL = "com.kayuh.kayuh/tracking"
        private const val STEPS_CHANNEL = "com.kayuh.kayuh/steps"
        private const val OAUTH_CHANNEL = "com.kayuh.kayuh/oauth"
        private const val BLE_CHANNEL = "com.kayuh.kayuh/ble"
        private const val UPDATE_CHANNEL = "com.kayuh.kayuh/update"
    }

    private var notifChannel: MethodChannel? = null
    private var notifActionReceiver: BroadcastReceiver? = null
    private var bleHelper: BlePermissionHelper? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, COMPASS_CHANNEL)
            .setStreamHandler(CompassStreamHandler(this))

        val notifHelper = RecordingNotificationHelper(this)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIF_CHANNEL)
        notifChannel = channel
        channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> {
                        notifHelper.requestPermission()
                        result.success(null)
                    }
                    "requestIgnoreBatteryOptimization" -> {
                        requestIgnoreBatteryOptimizationIfNeeded()
                        result.success(null)
                    }
                    "showOrUpdate" -> {
                        val title = call.argument<String>("title") ?: "Kayuh"
                        val body = call.argument<String>("body") ?: ""
                        val isPaused = call.argument<Boolean>("isPaused") ?: false
                        notifHelper.showOrUpdate(title, body, isPaused)
                        result.success(null)
                    }
                    "cancel" -> {
                        notifHelper.cancel()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TRACKING_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        val clearBuffer = call.argument<Boolean>("clearBuffer") ?: true
                        if (clearBuffer) {
                            KayuhTrackingService.clearPoints(this)
                        }
                        val intent = Intent(this, KayuhTrackingService::class.java).apply {
                            action = KayuhTrackingService.ACTION_START
                            putExtra(
                                KayuhTrackingService.EXTRA_TITLE,
                                call.argument<String>("title") ?: "Kayuah sedang merekam rute",
                            )
                            putExtra(
                                KayuhTrackingService.EXTRA_BODY,
                                call.argument<String>("body") ?: "Perekaman GPS berjalan di latar belakang.",
                            )
                            putExtra(
                                KayuhTrackingService.EXTRA_PAUSED,
                                call.argument<Boolean>("isPaused") ?: false,
                            )
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(null)
                    }
                    "update" -> {
                        val intent = Intent(this, KayuhTrackingService::class.java).apply {
                            action = KayuhTrackingService.ACTION_UPDATE
                            putExtra(
                                KayuhTrackingService.EXTRA_TITLE,
                                call.argument<String>("title") ?: "Kayuah sedang merekam rute",
                            )
                            putExtra(
                                KayuhTrackingService.EXTRA_BODY,
                                call.argument<String>("body") ?: "",
                            )
                            putExtra(
                                KayuhTrackingService.EXTRA_PAUSED,
                                call.argument<Boolean>("isPaused") ?: false,
                            )
                        }
                        startService(intent)
                        result.success(null)
                    }
                    "stop" -> {
                        val intent = Intent(this, KayuhTrackingService::class.java).apply {
                            action = KayuhTrackingService.ACTION_STOP
                        }
                        startService(intent)
                        KayuhTrackingService.clearPoints(this)
                        result.success(null)
                    }
                    "drainPoints" -> {
                        result.success(KayuhTrackingService.drainPoints(this))
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, STEPS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startStepMonitor" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.ACTIVITY_RECOGNITION,
                            ) == PackageManager.PERMISSION_GRANTED
                            if (!granted) {
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                                    1002,
                                )
                            }
                        }
                        val intent = Intent(this, KayuhStepMonitorService::class.java)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(null)
                    }
                    "getTodayStepStats" -> {
                        result.success(KayuhStepMonitorService.getTodayStats(this))
                    }
                    else -> result.notImplemented()
                }
            }

        registerNotifActionReceiver()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, OAUTH_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "launchUrl") {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("INVALID_URL", "URL kosong", null)
                    } else {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(null)
                    }
                } else {
                    result.notImplemented()
                }
            }

        val ble = BlePermissionHelper(this)
        bleHelper = ble
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BLE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "ensureBluetoothReady") {
                    ble.ensureBluetoothReady(result)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showUpdateNotification" -> {
                        val title = call.argument<String>("title") ?: "Update Baru Kayuah"
                        val body = call.argument<String>("body")
                            ?: "Versi terbaru aplikasi Kayuah siap dipasang."
                        showUpdateNotification(title, body)
                        result.success(true)
                    }
                    "saveImageToGallery" -> {
                        val path = call.argument<String>("path")
                        val fileName = call.argument<String>("name")
                            ?: "kayuah_${System.currentTimeMillis()}.png"
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_PATH", "Path gambar kosong", null)
                        } else {
                            try {
                                val saved = saveImageToGallery(File(path), fileName)
                                result.success(saved)
                            } catch (e: Exception) {
                                result.error("GALLERY_ERROR", e.message, null)
                            }
                        }
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_PATH", "Path APK kosong", null)
                        } else {
                            try {
                                val file = File(path)
                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "$packageName.fileprovider",
                                    file,
                                )
                                val intent = Intent(Intent.ACTION_VIEW).apply {
                                    setDataAndType(
                                        uri,
                                        "application/vnd.android.package-archive",
                                    )
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("INSTALL_ERROR", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun showUpdateNotification(title: String, body: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE)
            as? android.app.NotificationManager ?: return
        val channelId = "kayuah_updates"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = android.app.NotificationChannel(
                channelId,
                "Pembaruan Aplikasi Kayuah",
                android.app.NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Pemberitahuan saat versi baru aplikasi Kayuah tersedia."
            }
            manager.createNotificationChannel(ch)
        }
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or
                android.app.PendingIntent.FLAG_IMMUTABLE
        } else {
            android.app.PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pendingIntent = android.app.PendingIntent.getActivity(this, 7711, openIntent, piFlags)
        val notif = androidx.core.app.NotificationCompat.Builder(this, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(androidx.core.app.NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(androidx.core.app.NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .build()
        try {
            manager.notify(7711, notif)
        } catch (_: Exception) {}
    }

    private fun saveImageToGallery(srcFile: File, displayName: String): Boolean {
        if (!srcFile.exists()) return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = android.content.ContentValues().apply {
                put(android.provider.MediaStore.Images.Media.DISPLAY_NAME, displayName)
                put(android.provider.MediaStore.Images.Media.MIME_TYPE, "image/png")
                put(
                    android.provider.MediaStore.Images.Media.RELATIVE_PATH,
                    "${android.os.Environment.DIRECTORY_PICTURES}/Kayuah",
                )
                put(android.provider.MediaStore.Images.Media.IS_PENDING, 1)
            }
            val resolver = contentResolver
            val uri = resolver.insert(
                android.provider.MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                values,
            ) ?: return false
            resolver.openOutputStream(uri)?.use { out ->
                srcFile.inputStream().use { input -> input.copyTo(out) }
            } ?: return false
            values.clear()
            values.put(android.provider.MediaStore.Images.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            true
        } else {
            @Suppress("DEPRECATION")
            val dir = File(
                android.os.Environment.getExternalStoragePublicDirectory(
                    android.os.Environment.DIRECTORY_PICTURES,
                ),
                "Kayuah",
            )
            dir.mkdirs()
            val dst = File(dir, displayName)
            srcFile.copyTo(dst, overwrite = true)
            android.media.MediaScannerConnection.scanFile(
                this,
                arrayOf(dst.absolutePath),
                arrayOf("image/png"),
                null,
            )
            true
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (bleHelper?.onRequestPermissionsResult(requestCode, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (bleHelper?.onActivityResult(requestCode, resultCode) == true) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun registerNotifActionReceiver() {
        notifActionReceiver?.let { unregisterReceiver(it) }
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val action = when (intent?.action) {
                    RecordingNotificationHelper.ACTION_PAUSE -> "pause"
                    RecordingNotificationHelper.ACTION_RESUME -> "resume"
                    RecordingNotificationHelper.ACTION_STOP -> "stop"
                    else -> null
                } ?: return
                notifChannel?.invokeMethod("onAction", action)
            }
        }
        val filter = IntentFilter().apply {
            addAction(RecordingNotificationHelper.ACTION_PAUSE)
            addAction(RecordingNotificationHelper.ACTION_RESUME)
            addAction(RecordingNotificationHelper.ACTION_STOP)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(receiver, filter)
        }
        notifActionReceiver = receiver
    }

    override fun onDestroy() {
        notifActionReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: IllegalArgumentException) {}
        }
        notifActionReceiver = null
        super.onDestroy()
    }

    private fun requestIgnoreBatteryOptimizationIfNeeded() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
        if (pm.isIgnoringBatteryOptimizations(packageName)) return
        val prefs = getSharedPreferences("kayuh_prefs", Context.MODE_PRIVATE)
        if (prefs.getBoolean("battery_opt_prompted", false)) return
        prefs.edit().putBoolean("battery_opt_prompted", true).apply()
        try {
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
        } catch (_: Exception) {}
    }
}

private class CompassStreamHandler(
    private val context: Context,
) : EventChannel.StreamHandler, SensorEventListener {
    private val sensorManager =
        context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var eventSink: EventChannel.EventSink? = null

    private val rotationMatrix = FloatArray(9)
    private val adjustedMatrix = FloatArray(9)
    private val orientation = FloatArray(3)
    private val accelValues = FloatArray(3)
    private val magValues = FloatArray(3)
    private var hasAccel = false
    private var hasMag = false
    private var lastEmitNs = 0L

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        hasAccel = false
        hasMag = false
        lastEmitNs = 0L

        val rotSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
            ?: sensorManager.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)

        if (rotSensor != null) {
            sensorManager.registerListener(this, rotSensor, SensorManager.SENSOR_DELAY_GAME)
            return
        }

        val accel = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val mag = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (accel != null && mag != null) {
            sensorManager.registerListener(this, accel, SensorManager.SENSOR_DELAY_GAME)
            sensorManager.registerListener(this, mag, SensorManager.SENSOR_DELAY_GAME)
        }
    }

    override fun onCancel(arguments: Any?) {
        sensorManager.unregisterListener(this)
        eventSink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        val sink = eventSink ?: return
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR,
            Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR -> {
                SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                emitAzimuth(sink)
            }
            Sensor.TYPE_ACCELEROMETER -> {
                System.arraycopy(event.values, 0, accelValues, 0, 3)
                hasAccel = true
                if (hasMag && SensorManager.getRotationMatrix(rotationMatrix, null, accelValues, magValues)) {
                    emitAzimuth(sink)
                }
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                System.arraycopy(event.values, 0, magValues, 0, 3)
                hasMag = true
                if (hasAccel && SensorManager.getRotationMatrix(rotationMatrix, null, accelValues, magValues)) {
                    emitAzimuth(sink)
                }
            }
        }
    }

    private fun emitAzimuth(sink: EventChannel.EventSink) {
        // Batasi emisi ke ~30 Hz agar hemat baterai namun tetap sangat halus.
        val now = System.nanoTime()
        if (now - lastEmitNs < 30_000_000L) return
        lastEmitNs = now

        val rotation = currentDisplayRotation()
        when (rotation) {
            Surface.ROTATION_90 -> SensorManager.remapCoordinateSystem(
                rotationMatrix, SensorManager.AXIS_Y, SensorManager.AXIS_MINUS_X, adjustedMatrix,
            )
            Surface.ROTATION_180 -> SensorManager.remapCoordinateSystem(
                rotationMatrix, SensorManager.AXIS_MINUS_X, SensorManager.AXIS_MINUS_Y, adjustedMatrix,
            )
            Surface.ROTATION_270 -> SensorManager.remapCoordinateSystem(
                rotationMatrix, SensorManager.AXIS_MINUS_Y, SensorManager.AXIS_X, adjustedMatrix,
            )
            else -> System.arraycopy(rotationMatrix, 0, adjustedMatrix, 0, 9)
        }

        // Proyeksi arah depan HP (+Y saat datar/miring, beralih halus ke -Z saat HP tegak)
        // agar arah kompas tidak berbalik 90-180 derajat saat HP dimiringkan ke pengguna.
        val yUp = kotlin.math.abs(adjustedMatrix[7])
        val verticalBlend = ((yUp - 0.55) / 0.35).coerceIn(0.0, 1.0)
        val forwardEast =
            adjustedMatrix[1] * (1.0 - verticalBlend) + (-adjustedMatrix[2]) * verticalBlend
        val forwardNorth =
            adjustedMatrix[4] * (1.0 - verticalBlend) + (-adjustedMatrix[5]) * verticalBlend

        var degrees = Math.toDegrees(kotlin.math.atan2(forwardEast, forwardNorth))
        degrees = ((degrees % 360.0) + 360.0) % 360.0
        sink.success(degrees)
    }

    @Suppress("DEPRECATION")
    private fun currentDisplayRotation(): Int {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            context.display?.let { return it.rotation }
        }
        val wm = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        return wm.defaultDisplay.rotation
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}
