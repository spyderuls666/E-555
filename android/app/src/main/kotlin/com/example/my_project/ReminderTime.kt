package com.mycompany.e555manual

import java.util.Calendar
import java.util.TimeZone

/** Next local wall-clock occurrence; strictly after now, never a fixed 24h interval. */
object ReminderTime {
    fun next(now: Long, hour: Int, minute: Int, zone: TimeZone = TimeZone.getDefault()): Long {
        require(hour in 0..23 && minute in 0..59)
        val current = Calendar.getInstance(zone).apply { timeInMillis = now }
        fun candidate(dayOffset: Int): Calendar = (current.clone() as Calendar).apply {
            add(Calendar.DAY_OF_YEAR, dayOffset)
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val today = candidate(0).timeInMillis
        return if (today > now) today else candidate(1).timeInMillis
    }
}
