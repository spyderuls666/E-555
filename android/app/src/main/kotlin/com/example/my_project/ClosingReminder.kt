package com.mycompany.e555manual

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log

/** Device-local daily reminder, independent of Flutter, network and SQLite. */
object ClosingReminder {
    private const val PREFS = "e555_closing_reminder_v9b"
    private const val CHANNEL = "e555_daily_closing_v1"
    private const val ACTION = "com.mycompany.e555manual.CLOSING_REMINDER"
    private const val REQUEST = 55501
    private const val DAILY_ID = 55502
    private const val TEST_ID = 55503
    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    private fun manager(c: Context) = requireNotNull(c.getSystemService(NotificationManager::class.java))
    private fun alarms(c: Context) = requireNotNull(c.getSystemService(AlarmManager::class.java))
    private fun intent(c: Context) = Intent(c, ClosingReminderReceiver::class.java).setAction(ACTION)
    private fun pending(c: Context, flags: Int): PendingIntent? =
        PendingIntent.getBroadcast(c, REQUEST, intent(c), flags or PendingIntent.FLAG_IMMUTABLE)

    fun createChannel(c: Context) {
        if (Build.VERSION.SDK_INT >= 26) {
            manager(c).createNotificationChannel(NotificationChannel(CHANNEL,
                "Peringatan tutup kedai", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "Peringatan harian E-555 untuk menyemak rekod kewangan"
            })
        }
    }
    fun allowed(c: Context): Boolean {
        createChannel(c)
        if (Build.VERSION.SDK_INT >= 33 && c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return false
        if (!manager(c).areNotificationsEnabled()) return false
        return Build.VERSION.SDK_INT < 26 || manager(c).getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE
    }
    fun exactAllowed(c: Context): Boolean =
        Build.VERSION.SDK_INT < 31 || alarms(c).canScheduleExactAlarms()

    fun status(c: Context): Map<String, Any> {
        val p = prefs(c)
        return mapOf("enabled" to p.getBoolean("enabled", false), "hour" to p.getInt("hour", 22),
            "minute" to p.getInt("minute", 0), "next" to p.getLong("next", 0L),
            "allowed" to allowed(c), "exactAllowed" to exactAllowed(c),
            "exactScheduled" to (p.getBoolean("enabled", false) && p.getLong("next", 0L) > 0L &&
                p.getBoolean("exact", false) && exactAllowed(c)))
    }
    private fun cancelAlarm(c: Context) {
        pending(c, PendingIntent.FLAG_NO_CREATE)?.let { alarms(c).cancel(it); it.cancel() }
    }
    private fun schedule(c: Context) {
        val p = prefs(c)
        if (!p.getBoolean("enabled", false)) return
        val next = ReminderTime.next(System.currentTimeMillis(), p.getInt("hour", 22), p.getInt("minute", 0))
        val alarm = pending(c, PendingIntent.FLAG_UPDATE_CURRENT) ?: error("PendingIntent unavailable")
        // One wall-clock alarm per day; no repeating API (repeating alarms are inexact).
        var exact = false
        if (exactAllowed(c)) {
            try {
                alarms(c).setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, alarm)
                exact = true
            } catch (e: SecurityException) {
                Log.w("E555Reminder", "V9B.1 exact access unavailable; using ordinary alarm", e)
            }
        }
        if (!exact) alarms(c).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, alarm)
        if (!p.edit().putLong("next", next).putBoolean("exact", exact).commit()) {
            cancelAlarm(c); error("Gagal menyimpan jadual")
        }
        Log.i("E555Reminder", "V9B.1 scheduled mode=${if (exact) "exact" else "inexact"} next=$next")
    }
    fun configure(c: Context, enabled: Boolean, hour: Int, minute: Int): Map<String, Any> {
        require(hour in 0..23 && minute in 0..59)
        if (enabled && !allowed(c)) error("Notifikasi tidak dibenarkan")
        val p = prefs(c)
        val oldEnabled = p.getBoolean("enabled", false)
        val oldHour = p.getInt("hour", 22)
        val oldMinute = p.getInt("minute", 0)
        if (!p.edit().putBoolean("enabled", enabled).putInt("hour", hour).putInt("minute", minute).putLong("next", 0L).putBoolean("exact", false).commit()) error("Gagal menyimpan tetapan")
        try {
            cancelAlarm(c)
            if (enabled) schedule(c) else manager(c).cancel(DAILY_ID)
        } catch (e: Exception) {
            cancelAlarm(c)
            p.edit().putBoolean("enabled", oldEnabled).putInt("hour", oldHour).putInt("minute", oldMinute).putLong("next", 0L).putBoolean("exact", false).commit()
            if (oldEnabled) runCatching { schedule(c) }
            throw e
        }
        return status(c)
    }
    /** Restore after reboot, clock/time-zone change, update or reopening after force stop. */
    fun restore(c: Context, force: Boolean = false) {
        createChannel(c)
        val p = prefs(c)
        if (!p.getBoolean("enabled", false)) return
        // Upgrade a V9B ordinary alarm after access is granted, or restore a
        // fallback when access has been revoked and the user reopens E-555.
        if (force || pending(c, PendingIntent.FLAG_NO_CREATE) == null || p.getLong("next", 0L) == 0L ||
            p.getBoolean("exact", false) != exactAllowed(c)) {
            cancelAlarm(c)
            schedule(c)
        }
    }
    fun deliver(c: Context, test: Boolean = false): Boolean {
        if (!allowed(c)) return false
        val launch = Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val open = PendingIntent.getActivity(c, 55504, launch, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val body = "Jangan lupa semak jualan, modal dan keuntungan anda hari ini."
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, CHANNEL) else Notification.Builder(c)
        val notification = builder.setSmallIcon(R.drawable.ic_e555_reminder)
            .setContentTitle(if (test) "E-555 — Ujian peringatan" else "Masa untuk tutup kedai!")
            .setContentText(body).setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(open).setAutoCancel(true).setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPriority(Notification.PRIORITY_DEFAULT).build()
        manager(c).notify(if (test) TEST_ID else DAILY_ID, notification)
        Log.i("E555Reminder", "V9B.1 notification posted test=$test")
        return true
    }
    fun receive(c: Context, action: String?) {
        if (action == ACTION) {
            val p = prefs(c)
            if (!p.getBoolean("enabled", false)) return
            val target = p.getLong("next", 0L)
            // Ignore stale/early delivery after a time change or cancellation.
            if (target <= 0L || System.currentTimeMillis() < target) return
            val deliveredAt = System.currentTimeMillis()
            try {
                val posted = deliver(c)
                Log.i("E555Reminder", "V9B.1 fired mode=${if (p.getBoolean("exact", false)) "exact" else "inexact"} target=$target actual=$deliveredAt lateMs=${deliveredAt - target} posted=$posted")
            } finally {
                // Drop the consumed token before creating tomorrow's alarm.
                cancelAlarm(c)
                schedule(c)
            }
        } else if (action == AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED) {
            restore(c)
        } else if (action in listOf(Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_TIME_CHANGED,
                Intent.ACTION_TIMEZONE_CHANGED, Intent.ACTION_MY_PACKAGE_REPLACED)) {
            restore(c, force = true)
        }
    }
}

class ClosingReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try { ClosingReminder.receive(context, intent.action) }
        catch (e: Exception) { Log.e("E555Reminder", "V9B.1 reminder receiver failed", e) }
    }
}
