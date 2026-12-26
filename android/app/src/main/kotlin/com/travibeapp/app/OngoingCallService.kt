package com.travibeapp.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Person
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.drawable.Icon
import android.os.Build
import android.os.IBinder

/**
 * Keeps the microphone on while a call is in the background and shows the
 * system's call notification (CallStyle, Android 12+), which
 * flutter_local_notifications does not support.
 */
class OngoingCallService : Service() {
    companion object {
        const val ACTION_OPEN = "com.travibeapp.app.OPEN_CALL"
        private const val ACTION_HANG_UP = "com.travibeapp.app.HANG_UP_CALL"
        private const val NOTIFICATION_ID = 7411
        // A channel's importance is fixed once created, so the old low one
        // ("ongoing_call", listed under Silent) is replaced by a new one.
        private const val CHANNEL = "ongoing_call_v2"
        private const val OLD_CHANNEL = "ongoing_call"

        /** "Hang up" on the notification; set while the app's engine runs. */
        var onHangUp: (() -> Unit)? = null
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_HANG_UP) {
            onHangUp?.invoke() ?: stopSelf()
            return START_NOT_STICKY
        }
        try {
            val notification = notification(intent)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (_: Exception) {
            // Not allowed right now: the call goes on while the app is open.
            stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun notification(intent: Intent?): Notification {
        fun text(key: String) = intent?.getStringExtra(key).orEmpty()
        val name = text("name").ifBlank { "Travibe" }
        val immutable = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val open = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java).setAction(ACTION_OPEN).addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP,
            ),
            immutable,
        )
        val hangUp = PendingIntent.getService(
            this, 0, Intent(this, OngoingCallService::class.java).setAction(ACTION_HANG_UP), immutable,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            createChannel(text("channelName"), text("channelDescription"))
            Notification.Builder(this, CHANNEL).setColorized(true)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this).setPriority(Notification.PRIORITY_DEFAULT)
        }
        builder.setSmallIcon(R.drawable.ic_call_notification)
            .setContentTitle(name)
            .setContentText(text("body"))
            .setContentIntent(open)
            .setCategory(Notification.CATEGORY_CALL)
            .setColor(0xFFE45C10.toInt())
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val person = Person.Builder().setName(name).setImportant(true).build()
            builder.setStyle(Notification.CallStyle.forOngoingCall(person, hangUp))
                .setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        } else {
            val icon = Icon.createWithResource(this, R.drawable.ic_call_notification)
            builder.addAction(Notification.Action.Builder(icon, text("hangUp"), hangUp).build())
        }
        return builder.build()
    }

    /** Default importance keeps it out of "Silent"; no sound during a call. */
    private fun createChannel(name: String, description: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)
        manager.deleteNotificationChannel(OLD_CHANNEL)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, name.ifBlank { "Travibe" }, NotificationManager.IMPORTANCE_DEFAULT).apply {
                this.description = description
                setSound(null, null)
                enableVibration(false)
                setShowBadge(false)
            },
        )
    }
}
