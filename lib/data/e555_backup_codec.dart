import 'dart:convert';
import 'dart:typed_data';

class E555BackupCodec {
  static Uint8List encode(List<Map<String, Object?>> rows) => Uint8List.fromList(utf8.encode(jsonEncode({
    'format': 'E555-transactions', 'version': 1, 'created': DateTime.now().toIso8601String(), 'transactions': rows,
  })));

  static List<Map<String, Object?>> decode(Uint8List bytes) {
    if (bytes.length > 20 * 1024 * 1024) throw const FormatException('Fail terlalu besar');
    final root = jsonDecode(utf8.decode(bytes));
    if (root is! Map || root['format'] != 'E555-transactions' || root['version'] != 1 || root['transactions'] is! List) {
      throw const FormatException('Bukan fail sandaran E-555');
    }
    final rows = root['transactions'] as List;
    if (rows.length > 100000) throw const FormatException('Terlalu banyak rekod');
    final ids = <int>{};
    final result = <Map<String, Object?>>[];
    for (final row in rows) {
      if (row is! Map) throw const FormatException('Rekod tidak sah');
      final id = row['id'], name = row['name'], qty = row['quantity'], cents = row['amount_cents'], date = row['date'];
      if (id is! int || id <= 0 || !ids.add(id) || name is! String || name.trim().isEmpty ||
          qty is! int || qty < 1 || qty > 1000000000 || cents is! int || cents <= 0 || cents > 9007199254740991 ||
          !['Jualan', 'Modal'].contains(row['type']) || !['Tunai', 'QR'].contains(row['payment']) ||
          !['voice', 'manual', 'unknown'].contains(row['source']) || date is! String || DateTime.tryParse(date) == null) {
        throw const FormatException('Rekod sandaran tidak sah');
      }
      result.add({'id':id,'name':name,'quantity':qty,'amount_cents':cents,'date':date,'type':row['type'],'payment':row['payment'],'source':row['source']});
    }
    return result;
  }
}
