package com.kayuh.kayuh

import android.Manifest
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.HandlerThread
import android.os.IBinder
import android.os.PowerManager
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.io.File

class KayuhTrackingService : Service(), LocationListener {
    companion object {
        const val ACTION_START = "com.kayuh.kayuh.TRACKING_START"
        const val ACTION_UPDATE = "com.kayuh.kayuh.TRACKING_UPDATE"
        const val ACTION_STOP = "com.kayuh.kayuh.TRACKING_STOP"
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val EXTRA_PAUSED = "isPaused"
        private const val TRACK_FILE = "kayuh_active_track.jsonl"

        private val bufferLock = Any()
        private val pendingPoints = mutableListOf<Map<String, Any>>()

        private fun trackFile(context: Context): File = File(context.filesDir, TRACK_FILE)

        private fun appendPointToDisk(context: Context, map: Map<String, Any>) {
            try {
                val json = JSONObject(map).toString()
                trackFile(context).appendText("$json\n")
            } catch (_: Exception) {}
        }

        private fun loadPointsFromDiskLocked(context: Context) {
            try {
                val f = trackFile(context)
                if (!f.exists()) return
                val lines = f.readLines()
                if (lines.isEmpty()) return
                val loaded = mutableListOf<Map<String, Any>>()
                for (line in lines) {
                    if (line.isBlank()) continue
                    val obj = JSONObject(line)
                    loaded.add(
                        mapOf(
                            "lat" to obj.optDouble("lat", 0.0),
                            "lng" to obj.optDouble("lng", 0.0),
                            "alt" to obj.optDouble("alt", 0.0),
                            "speed" to obj.optDouble("speed", 0.0),
                            "accuracy" to obj.optDouble("accuracy", 15.0),
                            "heading" to obj.optDouble("heading", -1.0),
                            "timestampMs" to obj.optLong("timestampMs", 0L),
                        ),
                    )
                }
                if (loaded.isNotEmpty() && pendingPoints.isEmpty()) {
                    pendingPoints.addAll(loaded)
                }
            } catch (_: Exception) {}
        }

        fun drainPoints(context: Context? = null): List<Map<String, Any>> {
            synchronized(bufferLock) {
                if (pendingPoints.isEmpty() && context != null) {
                    loadPointsFromDiskLocked(context)
                }
                if (pendingPoints.isEmpty()) return emptyList()
                val copy = pendingPoints.toList()
                pendingPoints.clear()
                try {
                    context?.let { trackFile(it).delete() }
                } catch (_: Exception) {}
                return copy
            }
        }

        fun clearPoints(context: Context? = null) {
            synchronized(bufferLock) {
                pendingPoints.clear()
                try {
                    context?.let { trackFile(it).delete() }
                } catch (_: Exception) {}
            }
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var locationManager: LocationManager? = null
    private var gpsThread: HandlerThread? = null
    private var listening = false
    private var lastGpsFixMs = 0L

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action ?: ACTION_START
        if (action == ACTION_STOP) {
            stopTracking()
            stopSelf()
            return START_NOT_STICKY
        }

        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "Kayuah sedang merekam rute"
        val body = intent?.getStringExtra(EXTRA_BODY)
            ?: "Perekaman GPS berjalan di latar belakang."
        val isPaused = intent?.getBooleanExtra(EXTRA_PAUSED, false) ?: false

        val notification = RecordingNotificationHelper.buildNotification(
            this,
            title,
            body,
            isPaused,
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                RecordingNotificationHelper.NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION,
            )
        } else {
            startForeground(RecordingNotificationHelper.NOTIFICATION_ID, notification)
        }

        if (action == ACTION_START && !listening) {
            acquireWakeLock()
            startLocationUpdates()
        }
        return START_STICKY
    }

    private fun acquireWakeLock() {
        if (wakeLock?.isHeld == true) return
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
        wakeLock = pm.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "kayuh:tracking_wakelock",
        ).apply {
            setReferenceCounted(false)
            acquire(12 * 60 * 60 * 1000L) // Maksimal 12 jam per sesi.
        }
    }

    private fun startLocationUpdates() {
        val fineGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION,
        ) == PackageManager.PERMISSION_GRANTED
        if (!fineGranted) return

        val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager ?: return
        locationManager = lm
        if (gpsThread == null || gpsThread?.isAlive != true) {
            gpsThread = HandlerThread("KayuhGpsThread").apply { start() }
        }
        val looper = gpsThread!!.looper
        listening = true

        try {
            if (lm.isProviderEnabled(LocationManager.GPS_PROVIDER)) {
                lm.requestLocationUpdates(
                    LocationManager.GPS_PROVIDER,
                    1000L,
                    0f,
                    this,
                    looper,
                )
            }
        } catch (_: Exception) {}

        try {
            if (lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)) {
                lm.requestLocationUpdates(
                    LocationManager.NETWORK_PROVIDER,
                    2000L,
                    0f,
                    this,
                    looper,
                )
            }
        } catch (_: Exception) {}

        try {
            lm.requestLocationUpdates(
                LocationManager.PASSIVE_PROVIDER,
                1000L,
                0f,
                this,
                looper,
            )
        } catch (_: Exception) {}
    }

    private fun stopTracking() {
        listening = false
        try {
            locationManager?.removeUpdates(this)
        } catch (_: Exception) {}
        locationManager = null
        try {
            gpsThread?.quitSafely()
        } catch (_: Exception) {}
        gpsThread = null
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {}
        wakeLock = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    override fun onDestroy() {
        stopTracking()
        super.onDestroy()
    }

    override fun onLocationChanged(location: Location) {
        val now = System.currentTimeMillis()
        if (location.provider == LocationManager.GPS_PROVIDER) {
            lastGpsFixMs = now
        } else {
            val sinceGps = now - lastGpsFixMs
            // Saat GPS satelit aktif dalam 5 detik terakhir, abaikan titik jaringan
            // agar jalur tidak melompat. Jika GPS terputus (layar mati / dalam saku /
            // di kendaraan), tetap terima titik jaringan/pasif hingga akurasi 120 m
            // supaya jalur tetap mengikuti belokan dan tidak menjadi garis lurus.
            if (sinceGps < 5000L) return
            val maxNetAcc = if (sinceGps >= 10000L) 120f else 65f
            if (location.accuracy > maxNetAcc) return
        }

        val speedMs = if (location.hasSpeed()) location.speed.toDouble() else 0.0
        val bearing = if (location.hasBearing()) location.bearing.toDouble() else -1.0
        val alt = if (location.hasAltitude()) location.altitude else 0.0
        val acc = if (location.hasAccuracy()) location.accuracy.toDouble() else 15.0

        val map = mapOf<String, Any>(
            "lat" to location.latitude,
            "lng" to location.longitude,
            "alt" to alt,
            "speed" to speedMs,
            "accuracy" to acc,
            "heading" to bearing,
            "timestampMs" to location.time,
        )
        synchronized(bufferLock) {
            // Batasi buffer agar aman di memori untuk sesi sangat panjang.
            if (pendingPoints.size >= 15000) {
                pendingPoints.removeAt(0)
            }
            pendingPoints.add(map)
            appendPointToDisk(this, map)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {}
}
