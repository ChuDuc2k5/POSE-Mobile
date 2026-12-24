package com.terava.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        @JvmStatic
        var isForeground: Boolean = false
    }

    private var pushChannel: MethodChannel? = null
    private var pushChannelReady = false
    private var pendingPush: Map<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // A recreated activity, or one reopened from recents, still holds the old intent.
        val replayed = savedInstanceState != null ||
            (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0
        if (!replayed) handlePushIntent(intent)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(
                NotificationChannel(
                    "terava_messages",
                    "Tin nhắn",
                    NotificationManager.IMPORTANCE_HIGH,
                ),
            )
            manager.createNotificationChannel(
                NotificationChannel(
                    "terava_updates",
                    "Lịch hẹn và cập nhật",
                    NotificationManager.IMPORTANCE_HIGH,
                ),
            )
        }
    }

    override fun onResume() {
        super.onResume()
        isForeground = true
    }

    override fun onPause() {
        isForeground = false
        super.onPause()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pushChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.terava.app/push")
        pushChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "listen" -> {
                    pushChannelReady = true
                    pendingPush?.let { sendPush(it) }
                    pendingPush = null
                    result.success(null)
                }
                "clearConversation" -> {
                    val conversationId = call.argument<String>("id")
                    if (!conversationId.isNullOrEmpty()) {
                        notificationManager().cancel(conversationId, notificationId(conversationId))
                    }
                    result.success(null)
                }
                "clearAll" -> {
                    notificationManager().cancelAll()
                    TeravaMessagingService.clearDeliveredMessages(this)
                    TeravaMessagingService.setMessagesAllowed(this, false)
                    result.success(null)
                }
                "allowMessages" -> {
                    TeravaMessagingService.setMessagesAllowed(this, true)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handlePushIntent(intent)
    }

    private fun handlePushIntent(intent: Intent?) {
        try {
            val data = intent?.let { validatedPushData(it) } ?: return
            if (pushChannelReady) sendPush(data) else pendingPush = data
        } catch (_: Exception) {
            // Notification intents are external input and must never crash launch.
        }
    }

    private fun validatedPushData(intent: Intent): Map<String, String>? {
        val screen = intent.getStringExtra("screen") ?: return null
        val id = intent.getStringExtra("id") ?: return null
        val kind = intent.getStringExtra("kind") ?: return null
        if (id.isBlank() || kind != "message" ||
            screen !in setOf("appointment", "inquiry", "conversation", "property", "lead")) {
            return null
        }
        val result = mutableMapOf("screen" to screen, "id" to id, "kind" to kind)
        val knownKeys = listOf("notificationId", "title", "body", "sentAt")
        knownKeys.forEach { key ->
            intent.getStringExtra(key)?.let { result[key] = it }
        }
        return result
    }

    private fun sendPush(data: Map<String, String>) {
        pushChannel?.invokeMethod("messageOpened", data)
    }

    private fun notificationManager(): NotificationManager =
        getSystemService(NotificationManager::class.java)

    private fun notificationId(conversationId: String): Int =
        conversationId.hashCode() and 0x7fffffff
}
