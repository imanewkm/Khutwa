package com.khutwa.app

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.SmsManager
import android.view.KeyEvent
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// - Detects a triple-press of volume-down (within 1.5s) and notifies Flutter to
///   fire an SOS. The key event is still passed through, so volume keeps working.
/// - Starts/stops the foreground service on request from Flutter.
class MainActivity : FlutterActivity() {
    private val sosChannelName = "com.khutwa.app/sos"
    private val serviceChannelName = "com.khutwa.app/service"
    private val depthChannelName = "com.khutwa.app/depth"
    private val smsChannelName = "com.khutwa.app/sms"
    private val callChannelName = "com.khutwa.app/call"
    private var sosChannel: MethodChannel? = null
    private var smsCounter = 0
    private val pressTimes = ArrayDeque<Long>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        sosChannel = MethodChannel(messenger, sosChannelName)

        MethodChannel(messenger, serviceChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val intent = Intent(this, KhutwaForegroundService::class.java)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }
                "stop" -> {
                    stopService(Intent(this, KhutwaForegroundService::class.java))
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // Autonomous SOS SMS. Sends directly via SmsManager (no app switch, no
        // internet) so a blind user never has to tap "send". SEND_SMS runtime
        // permission is requested from Dart before this is called.
        MethodChannel(messenger, smsChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "send" -> {
                    val phone = call.argument<String>("phone")
                    val message = call.argument<String>("message")
                    if (phone.isNullOrBlank() || message.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    sendSms(phone, message) { sent -> result.success(sent) }
                }
                else -> result.notImplemented()
            }
        }

        // Autonomous phone call (ACTION_CALL, not the dialer) so a successful SOS
        // can ring the contact directly to make sure they notice. Requires
        // CALL_PHONE, requested from Dart; falls back to the dialer on failure.
        MethodChannel(messenger, callChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "call" -> {
                    val phone = call.argument<String>("phone")
                    if (phone.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_CALL, Uri.parse("tel:$phone"))
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // Depth provider hook. Returns "unavailable" until an ARCore depth
        // session is wired up.
        MethodChannel(messenger, depthChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> result.success(false)
                "queryDepth" -> result.success(emptyList<Double>())
                else -> result.notImplemented()
            }
        }
    }

    /// Sends a text and reports once: true when Android confirms every part left
    /// the phone, false on any error (no signal, airplane mode, no credit) or if
    /// no answer comes within 20 seconds.
    private fun sendSms(phone: String, message: String, done: (Boolean) -> Unit) {
        val action = "$packageName.SMS_SENT.${smsCounter++}"
        val handler = Handler(Looper.getMainLooper())
        val app = applicationContext
        var pending = 0
        var finished = false
        lateinit var receiver: BroadcastReceiver

        fun finish(sent: Boolean) {
            if (finished) return
            finished = true
            handler.removeCallbacksAndMessages(null)
            try {
                app.unregisterReceiver(receiver)
            } catch (_: IllegalArgumentException) {
            }
            done(sent)
        }

        receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (resultCode != Activity.RESULT_OK) {
                    finish(false)
                } else if (--pending == 0) {
                    finish(true)
                }
            }
        }

        try {
            val sms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                getSystemService(SmsManager::class.java)
            } else {
                @Suppress("DEPRECATION") SmsManager.getDefault()
            }
            val parts = sms.divideMessage(message)
            pending = parts.size
            ContextCompat.registerReceiver(
                app, receiver, IntentFilter(action), ContextCompat.RECEIVER_NOT_EXPORTED,
            )
            val intents = ArrayList<PendingIntent>()
            for (i in parts.indices) {
                intents.add(
                    PendingIntent.getBroadcast(
                        app, i, Intent(action).setPackage(packageName),
                        PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_IMMUTABLE,
                    ),
                )
            }
            handler.postDelayed({ finish(false) }, 20_000L)
            sms.sendMultipartTextMessage(phone, null, parts, intents, null)
        } catch (_: Exception) {
            finish(false)
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
            val now = System.currentTimeMillis()
            pressTimes.addLast(now)
            while (pressTimes.isNotEmpty() && now - pressTimes.first() > 1500L) {
                pressTimes.removeFirst()
            }
            if (pressTimes.size >= 3) {
                pressTimes.clear()
                sosChannel?.invokeMethod("sos", null)
            }
        }
        return super.onKeyDown(keyCode, event)
    }
}
