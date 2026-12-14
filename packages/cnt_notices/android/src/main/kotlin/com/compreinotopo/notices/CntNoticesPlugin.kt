package com.compreinotopo.notices

import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class CntNoticesPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var activityBinding: ActivityPluginBinding? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "cnt_notices")
        channel?.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addOnNewIntentListener { intent ->
            deliver(intent)
            false
        }
        deliver(binding.activity.intent)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        onAttachedToActivity(binding)
    }

    override fun onDetachedFromActivity() {
        activityBinding = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val app = context
        if (app == null) {
            result.error("no-context", "Sem contexto", null)
            return
        }
        when (call.method) {
            "ensureChannels" -> {
                ensureChannels(app)
                result.success(null)
            }
            "show" -> {
                ensureChannels(app)
                show(app, call)
                result.success(null)
            }
            "openSettings" -> {
                val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, app.packageName)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                app.startActivity(intent)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun deliver(intent: Intent?) {
        val payload = intent?.getStringExtra(PAYLOAD) ?: return
        channel?.invokeMethod("opened", payload)
    }

    private fun show(context: Context, call: MethodCall) {
        val id = call.argument<Int>("id") ?: 0
        val channelId = call.argument<String>("channel") ?: "carteira_datas"
        val title = call.argument<String>("title") ?: ""
        val body = call.argument<String>("body") ?: ""
        val payload = call.argument<String>("payload") ?: "agenda"
        val publicText = call.argument<String>("publicText") ?: "Evento da carteira"
        val launch = Intent().setClassName(context, "com.compreinotopo.app.MainActivity").apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(PAYLOAD, payload)
        }
        val pending = PendingIntent.getActivity(
            context,
            id,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val icon = context.applicationInfo.icon
        val publicNotification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(icon)
            .setContentTitle(publicText)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .build()
        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(icon)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setPublicVersion(publicNotification)
            .setContentIntent(pending)
            .setAutoCancel(true)
            .build()
        manager.notify(id, notification)
    }

    private fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(
            NotificationChannel("carteira_datas", "Datas da carteira", NotificationManager.IMPORTANCE_DEFAULT),
        )
        manager.createNotificationChannel(
            NotificationChannel("cvm_fatos", "Fatos relevantes", NotificationManager.IMPORTANCE_HIGH),
        )
        manager.createNotificationChannel(
            NotificationChannel("cvm_documentos", "Documentos da carteira", NotificationManager.IMPORTANCE_DEFAULT),
        )
    }

    companion object {
        const val PAYLOAD = "notice_payload"
    }
}
