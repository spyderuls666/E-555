import 'package:flutter/services.dart';

/// Native Android preferences are the single source of truth for the schedule.
class E555ReminderStatus {
  const E555ReminderStatus({required this.enabled, required this.hour,
    required this.minute, required this.next, required this.allowed,
    required this.exactAllowed, required this.exactScheduled});
  final bool enabled;
  final int hour;
  final int minute;
  final DateTime? next;
  final bool allowed;
  final bool exactAllowed;
  final bool exactScheduled;

  factory E555ReminderStatus.fromMap(Map<Object?, Object?> map) {
    final timestamp = (map['next'] as num?)?.toInt() ?? 0;
    return E555ReminderStatus(enabled: map['enabled'] == true,
      hour: (map['hour'] as num).toInt(), minute: (map['minute'] as num).toInt(),
      next: timestamp > 0 ? DateTime.fromMillisecondsSinceEpoch(timestamp) : null,
      allowed: map['allowed'] == true, exactAllowed: map['exactAllowed'] == true,
      exactScheduled: map['exactScheduled'] == true);
  }
}

class E555ClosingReminder {
  static const _channel = MethodChannel('e555/closing_reminder');
  static Future<E555ReminderStatus> status() async => E555ReminderStatus.fromMap(
    (await _channel.invokeMapMethod<Object?, Object?>('status'))!);
  static Future<E555ReminderStatus> configure(bool enabled, int hour, int minute) async =>
    E555ReminderStatus.fromMap((await _channel.invokeMapMethod<Object?, Object?>('configure',
      {'enabled': enabled, 'hour': hour, 'minute': minute}))!);
  static Future<bool> requestPermission() async =>
    await _channel.invokeMethod<bool>('requestPermission') ?? false;
  static Future<bool> test() async => await _channel.invokeMethod<bool>('test') ?? false;
  static Future<void> openExactSettings() async => _channel.invokeMethod<void>('openExactSettings');
  static Future<void> openSettings() async => _channel.invokeMethod<void>('openSettings');
}
