package com.mycompany.e555manual

import java.time.Instant
import java.util.TimeZone

fun main() {
    val my = TimeZone.getTimeZone("Asia/Kuala_Lumpur")
    val ny = TimeZone.getTimeZone("America/New_York")
    fun checkNext(name: String, now: String, h: Int, m: Int, expected: String, zone: TimeZone = my) {
        check(ReminderTime.next(Instant.parse(now).toEpochMilli(), h, m, zone) == Instant.parse(expected).toEpochMilli()) { name }
        println("PASS: $name")
    }
    checkNext("same day", "2026-12-12T10:00:00Z", 22, 0, "2026-12-12T14:00:00Z")
    checkNext("past time rolls over", "2026-12-12T15:00:00Z", 22, 0, "2026-12-13T14:00:00Z")
    checkNext("exact minute rolls over", "2026-12-12T14:00:00Z", 22, 0, "2026-12-13T14:00:00Z")
    checkNext("midnight", "2026-12-12T15:59:59Z", 0, 0, "2026-12-12T16:00:00Z")
    checkNext("year rollover", "2026-12-31T15:30:00Z", 22, 0, "2027-01-01T14:00:00Z")
    checkNext("DST wall clock", "2026-03-07T23:00:00Z", 10, 0, "2026-03-08T14:00:00Z", ny)
    checkNext("time zone changes", "2026-12-12T10:00:00Z", 22, 0, "2026-12-13T03:00:00Z", ny)
    check(runCatching { ReminderTime.next(0, 24, 0, my) }.isFailure)
    println("PASS: invalid hour rejected")
    println("E-555 V9B: 8 schedule-time checks passed.")
}
