package com.terava.app

import android.Manifest
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.Person
import androidx.core.content.ContextCompat
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import com.google.firebase.messaging.RemoteMessage
import io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingService
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class TeravaMessagingService : FlutterFirebaseMessagingService() {
    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        super.onMessageReceived(remoteMessage)
        if (MainActivity.isForeground) return
        // Nobody is signed in: a late message belongs to the account that left.
        if (!getSharedPreferences(PREFERENCES, MODE_PRIVATE).getBoolean(MESSAGES_ALLOWED, true)) return
        val data = remoteMessage.data
        if (data["kind"] != "message" || data["screen"] != "conversation") return
        val conversationId = data["id"]?.takeIf { it.isNotBlank() } ?: return
        val title = data["title"]?.takeIf { it.isNotBlank() } ?: return
        val body = data["body"] ?: return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                return
            }
            val messageId = data["notificationId"] ?: remoteMessage.messageId
            if (!rememberMessage(messageId)) return
            showMessage(
                conversationId,
                title,
                body,
                data["sentAt"],
                data["notificationId"] ?: remoteMessage.messageId,
            )
        } catch (_: Exception) {
            // Push payloads are untrusted input and must never crash the service.
        }
    }

    private fun rememberMessage(messageId: String?): Boolean {
        if (messageId.isNullOrBlank()) return true
        val preferences = getSharedPreferences(PREFERENCES, MODE_PRIVATE)
        val ids = preferences.getStringSet(DELIVERED_IDS, emptySet())?.toMutableSet() ?: mutableSetOf()
        if (messageId in ids) return false
        if (ids.size >= 64) ids.remove(ids.first())
        ids.add(messageId)
        preferences.edit().putStringSet(DELIVERED_IDS, ids).apply()
        return true
    }

    private fun showMessage(
        conversationId: String,
        title: String,
        body: String,
        sentAt: String?,
        notificationId: String?,
    ) {
        val manager = getSystemService(NotificationManager::class.java)
        val id = notificationId(conversationId)
        val previous = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            manager.activeNotifications.firstOrNull { it.tag == conversationId && it.id == id }
        } else {
            null
        }
        val previousStyle = previous?.notification?.let {
            NotificationCompat.MessagingStyle.extractMessagingStyleFromNotification(it)
        }
        val avatar = IconCompat.createWithAdaptiveBitmap(initialsBitmap(title))
        val sender = Person.Builder()
            .setKey(conversationId)
            .setName(title)
            .setIcon(avatar)
            .build()
        val style = NotificationCompat.MessagingStyle(
            Person.Builder().setName("TERAVA").build(),
        )
        previousStyle?.messages?.takeLast(7)?.forEach { old ->
            style.addMessage(old.text, old.timestamp, old.person)
        }
        style.addMessage(body, parseTimestamp(sentAt), sender)
        val openIntent = Intent(this, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("screen", "conversation")
            putExtra("id", conversationId)
            putExtra("kind", "message")
            notificationId?.let { putExtra("notificationId", it) }
            putExtra("title", title)
            putExtra("body", body)
            sentAt?.let { putExtra("sentAt", it) }
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            id,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        // Android shows a card with a large avatar only for a published conversation.
        val shortcut = ShortcutInfoCompat.Builder(this, conversationId)
            .setShortLabel(title)
            .setLongLived(true)
            .setPerson(sender)
            .setIcon(avatar)
            .setIntent(shortcutIntent(conversationId))
            .build()
        ShortcutManagerCompat.pushDynamicShortcut(this, shortcut)
        val notification = NotificationCompat.Builder(this, "terava_messages")
            .setShortcutInfo(shortcut)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(ContextCompat.getColor(this, R.color.terava_notification_accent))
            .setStyle(style)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .setGroup(GROUP_KEY)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .build()
        manager.notify(conversationId, id, notification)
    }

    private fun shortcutIntent(conversationId: String) =
        Intent(this, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("screen", "conversation")
            putExtra("id", conversationId)
            putExtra("kind", "message")
        }

    private fun parseTimestamp(value: String?): Long {
        if (value.isNullOrBlank()) return System.currentTimeMillis()
        return try {
            SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSSX", Locale.US).parse(value)?.time
                ?: System.currentTimeMillis()
        } catch (_: Exception) {
            try {
                SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssX", Locale.US).parse(value)?.time
                    ?: System.currentTimeMillis()
            } catch (_: Exception) {
                System.currentTimeMillis()
            }
        }
    }

    private fun initialsBitmap(name: String): Bitmap {
        val initials = name.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }
        val value = when {
            initials.isEmpty() -> "?"
            initials.size == 1 -> initials.first().take(1).uppercase()
            else -> "${initials.first().take(1)}${initials.last().take(1)}".uppercase()
        }
        val bitmap = Bitmap.createBitmap(216, 216, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawColor(0xFFE2DDD3.toInt())
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFF1B1B19.toInt()
            textSize = 48f
            textAlign = Paint.Align.CENTER
            typeface = Typeface.DEFAULT_BOLD
        }
        canvas.drawText(value, 108f, 125f, paint)
        return bitmap
    }

    private fun notificationId(conversationId: String): Int =
        conversationId.hashCode() and 0x7fffffff

    companion object {
        private const val PREFERENCES = "terava_push"
        private const val DELIVERED_IDS = "delivered_message_ids"
        private const val GROUP_KEY = "terava_messages"
        private const val MESSAGES_ALLOWED = "messages_allowed"

        fun setMessagesAllowed(context: android.content.Context, allowed: Boolean) {
            context.getSharedPreferences(PREFERENCES, android.content.Context.MODE_PRIVATE)
                .edit()
                .putBoolean(MESSAGES_ALLOWED, allowed)
                .apply()
        }

        fun clearDeliveredMessages(context: android.content.Context) {
            // Names of the previous account must not stay on the phone after signing out.
            val conversations = ShortcutManagerCompat
                .getShortcuts(
                    context,
                    ShortcutManagerCompat.FLAG_MATCH_DYNAMIC or ShortcutManagerCompat.FLAG_MATCH_CACHED,
                )
                .map { it.id }
            ShortcutManagerCompat.removeLongLivedShortcuts(context, conversations)
            context.getSharedPreferences(PREFERENCES, android.content.Context.MODE_PRIVATE)
                .edit()
                .remove(DELIVERED_IDS)
                .apply()
        }
    }
}
