package com.kayuh.kayuh

import android.Manifest
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat

class RecordingNotificationHelper(private val activity: Activity) {
    companion object {
        private const val CHANNEL_ID = "kayuh_recording"
        private const val CHANNEL_NAME = "Rekam Rute Kayuh"
        private const val NOTIFICATION_ID = 7001
        private const val REQ_POST_NOTIF = 1001

        const val ACTION_PAUSE = "com.kayuh.kayuh.NOTIF_PAUSE"
        const val ACTION_RESUME = "com.kayuh.kayuh.NOTIF_RESUME"
        const val ACTION_STOP = "com.kayuh.kayuh.NOTIF_STOP"
    }

    private val manager: NotificationManager =
        activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private val largeLogoBitmap: Bitmap? by lazy {
        val drawable = ContextCompat.getDrawable(activity, R.drawable.ic_launcher_foreground)
            ?: return@lazy null
        val size = 128
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, size, size)
        drawable.draw(canvas)
        bitmap
    }

    fun requestPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                activity,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                ActivityCompat.requestPermissions(
                    activity,
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    REQ_POST_NOTIF,
                )
            }
        }
    }

    fun showOrUpdate(title: String, body: String, isPaused: Boolean) {
        ensureChannel()
        val intent = Intent(activity, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val pendingIntent = PendingIntent.getActivity(activity, 0, intent, pendingFlags)

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(activity, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(activity)
        }

        builder
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(R.drawable.ic_kayuh_notif)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(pendingIntent)

        largeLogoBitmap?.let { builder.setLargeIcon(it) }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            builder
                .setColor(0xFFD94F1E.toInt())
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setCategory(Notification.CATEGORY_WORKOUT)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val toggleAction = if (isPaused) ACTION_RESUME else ACTION_PAUSE
            val toggleLabel = if (isPaused) "Lanjutkan" else "Jeda"
            val toggleIcon = if (isPaused) {
                android.R.drawable.ic_media_play
            } else {
                android.R.drawable.ic_media_pause
            }

            builder.addAction(
                Notification.Action.Builder(
                    toggleIcon,
                    toggleLabel,
                    actionPendingIntent(toggleAction, 1),
                ).build(),
            )
            builder.addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_delete,
                    "Hentikan",
                    actionPendingIntent(ACTION_STOP, 2),
                ).build(),
            )
        }

        manager.notify(NOTIFICATION_ID, builder.build())
    }

    private fun actionPendingIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(action).setPackage(activity.packageName)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(activity, requestCode, intent, flags)
    }

    fun cancel() {
        manager.cancel(NOTIFICATION_ID)
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (manager.getNotificationChannel(CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "Menampilkan status perekaman rute di latar belakang dan layar kunci"
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setSound(null, null)
                enableVibration(false)
            }
            manager.createNotificationChannel(channel)
        }
    }
}
