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
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.content.ContextCompat

class KayuhTrackingService : Service(), LocationListener {
    companion object {
        const val ACTION_START = "com.kayuh.kayuh.TRACKING_START"
        const val ACTION_UPDATE = "com.kayuh.kayuh.TRACKING_UPDATE"
        const val ACTION_STOP = "com.kayuh.kayuh.TRACKING_STOP"
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val EXTRA_PAUSED = "isPaused"

        private val bufferLock = Any()
        private val pendingPoints = mutableListOf<Map<String, Any>>()

        fun drainPoints(): List<Map<String, Any>> {
            synchronized(bufferLock) {
                if (pendingPoints.isEmpty()) return emptyList()
                val copy = pendingPoints.toList()
                pendingPoints.clear()
                return copy
            }
        }

        fun clearPoints() {
            synchronized(bufferLock) {
                pendingPoints.clear()
            }
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var locationManager: LocationManager? = null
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
        listening = true

        try {
            if (lm.isProviderEnabled(LocationManager.GPS_PROVIDER)) {
                lm.requestLocationUpdates(
                    LocationManager.GPS_PROVIDER,
                    1000L,
                    0f,
                    this,
                    Looper.getMainLooper(),
                )
            }
        } catch (_: Exception) {}

        try {
            if (lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)) {
                lm.requestLocationUpdates(
                    LocationManager.NETWORK_PROVIDER,
                    3000L,
                    3f,
                    this,
                    Looper.getMainLooper(),
                )
            }
        } catch (_: Exception) {}
    }

    private fun stopTracking() {
        listening = false
        try {
            locationManager?.removeUpdates(this)
        } catch (_: Exception) {}
        locationManager = null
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
            // Abaikan titik jaringan jika GPS satelit aktif dalam 8 detik terakhir
            // atau akurasi jaringan terlalu kasar.
            if (now - lastGpsFixMs < 8000L || location.accuracy > 45f) return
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
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {}
}
