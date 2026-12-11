import 'dart:convert';
import 'dart:typed_data';
import '../lib/data/e555_backup_codec.dart';
void main() {
  final row = <String,Object?>{'id': 1,'name':'Nasi Lemak','quantity':3,'amount_cents':900,'type':'Jualan','payment':'QR','source':'voice','date':'2026-12-12T00:00:00.000'};
  void check(bool value, String label) { if (!value) throw StateError(label); print('PASS: $label'); }
  bool rejects(Uint8List bytes) { try { E555BackupCodec.decode(bytes); return false; } on FormatException { return true; } }
  final output = E555BackupCodec.decode(E555BackupCodec.encode([row])).single;
  check(row.entries.every((e) => output[e.key] == e.value), 'Exact record round trip');
  check(E555BackupCodec.decode(E555BackupCodec.encode([])).isEmpty, 'Empty valid backup');
  check(rejects(E555BackupCodec.encode([row,row])), 'Duplicate ID rejected');
  check(rejects(E555BackupCodec.encode([{...row,'amount_cents':-1}])), 'Negative amount rejected');
  check(rejects(E555BackupCodec.encode([{...row,'quantity':0}])), 'Invalid quantity rejected');
  check(rejects(E555BackupCodec.encode([{...row,'date':'wrong'}])), 'Invalid date rejected');
  check(rejects(E555BackupCodec.encode([{...row,'payment':'Other'}])), 'Invalid payment rejected');
  check(rejects(Uint8List.fromList(utf8.encode('{"format":"other"}'))), 'Foreign backup rejected');
  print('E-555 V9 Complete: 8 backup checks passed.');
}
