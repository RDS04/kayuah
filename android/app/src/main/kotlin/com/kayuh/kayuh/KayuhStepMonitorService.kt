package com.kayuh.kayuh

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class KayuhStepMonitorService : Service(), SensorEventListener {
    companion object {
        private const val PREFS = "kayuh_step_prefs"
        private const val CHANNEL_ID = "kayuh_step_monitor"
        private const val FG_NOTIF_ID = 7003
        private const val SUMMARY_NOTIF_ID = 7002

        private fun todayKey(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        fun getTodayStats(context: Context): Map<String, Any> {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val key = todayKey()
            val steps = prefs.getInt("steps_$key", 0)
            val minutes = prefs.getFloat("minutes_$key", 0f).toDouble()
            val calories = steps * 0.04
            return mapOf(
                "steps" to steps,
                "calories" to calories,
                "minutes" to minutes,
            )
        }
    }

    private var sensorManager: SensorManager? = null
    private var lastCounterValue: Int = -1
    private var sessionSteps: Int = 0
    private val handler = Handler(Looper.getMainLooper())
    private val stopSummaryRunnable = Runnable { postStoppedSummaryNotification() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ensureChannels()
        val notif = buildForegroundNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(FG_NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH)
        } else {
            startForeground(FG_NOTIF_ID, notif)
        }
        registerStepSensor()
        return START_STICKY
    }

    private fun registerStepSensor() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACTIVITY_RECOGNITION,
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) return
        }
        val sm = getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
        sensorManager = sm
        sm.unregisterListener(this)
        val counter = sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (counter != null) {
            sm.registerListener(this, counter, SensorManager.SENSOR_DELAY_NORMAL)
            return
        }
        val detector = sm.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        if (detector != null) {
            sm.registerListener(this, detector, SensorManager.SENSOR_DELAY_NORMAL)
        }
    }

    override fun onSensorChanged(event: SensorEvent) {
        var delta = 0
        if (event.sensor.type == Sensor.TYPE_STEP_COUNTER) {
            val total = event.values[0].toInt()
            if (lastCounterValue < 0 || total < lastCounterValue) {
                lastCounterValue = total
                return
            }
            delta = total - lastCounterValue
            lastCounterValue = total
        } else if (event.sensor.type == Sensor.TYPE_STEP_DETECTOR) {
            delta = event.values.size
        }
        if (delta <= 0 || delta > 500) return

        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val key = todayKey()
        val updatedSteps = prefs.getInt("steps_$key", 0) + delta
        val updatedMinutes = prefs.getFloat("minutes_$key", 0f) + (delta / 100f)
        prefs.edit()
            .putInt("steps_$key", updatedSteps)
            .putFloat("minutes_$key", updatedMinutes)
            .apply()

        sessionSteps += delta
        handler.removeCallbacks(stopSummaryRunnable)
        handler.postDelayed(stopSummaryRunnable, 20_000L)
    }

    private fun postStoppedSummaryNotification() {
        if (sessionSteps < 10) {
            sessionSteps = 0
            return
        }
        val stats = getTodayStats(this)
        val steps = (stats["steps"] as? Int) ?: 0
        val calories = ((stats["calories"] as? Double) ?: 0.0).toInt()
        sessionSteps = 0

        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pi = PendingIntent.getActivity(
            this,
            2,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        builder
            .setContentTitle("Kayuah · Aktivitas Terhitung")
            .setContentText("$steps langkah · $calories kkal terbakar hari ini")
            .setSmallIcon(R.drawable.ic_kayuh_notif)
            .setAutoCancel(true)
            .setContentIntent(pi)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            builder.setColor(0xFFD94F1E.toInt())
        }
        val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        mgr.notify(SUMMARY_NOTIF_ID, builder.build())
    }

    private fun buildForegroundNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        builder
            .setContentTitle("Kayuah · Penghitung Langkah Aktif")
            .setContentText("Langkah & kalori tetap dihitung otomatis di latar belakang.")
            .setSmallIcon(R.drawable.ic_kayuh_notif)
            .setOngoing(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            builder.setColor(0xFFD94F1E.toInt())
        }
        return builder.build()
    }

    private fun ensureChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (mgr.getNotificationChannel(CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Penghitung Langkah Kayuah",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                setSound(null, null)
                enableVibration(false)
            }
            mgr.createNotificationChannel(channel)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    override fun onDestroy() {
        handler.removeCallbacks(stopSummaryRunnable)
        sensorManager?.unregisterListener(this)
        super.onDestroy()
    }
}
