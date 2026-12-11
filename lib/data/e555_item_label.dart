// Legacy label parser for v1 migration; v2 reads structured fields.
class E555ItemLabel {
  final String name;
  final int quantity;
  const E555ItemLabel(this.name, this.quantity);

  static E555ItemLabel parse(String value) {
    final text = value.trim();
    final match = RegExp(r'\s*\(\s*(\d+)\s*(?:x|unit)\s*\)\s*$',
        caseSensitive: false).firstMatch(text);
    if (match == null) return E555ItemLabel(text, 1);
    final qty = int.tryParse(match.group(1)!);
    final base = text.substring(0, match.start).trim();
    if (qty == null || qty < 1 || qty > 1000000000 || base.isEmpty) return E555ItemLabel(text, 1);
    return E555ItemLabel(base, qty);
  }

  static E555ItemLabel fromRecord(Map<String, dynamic> row) {
    final name = row['name'].toString();
    final quantity = row['quantity'];
    // Explicit quantities take precedence; do not parse names of v2 records.
    if (quantity is int && quantity > 0) return E555ItemLabel(name, quantity);
    return parse(name);
  }

  String get historyLabel => '$name (${quantity}x)';
  String get storedLabel => historyLabel;
}

int e555Cents(Map<String, dynamic> row) => ((row['amount'] as num) * 100).round();
String e555Money(int cents) => '${cents < 0 ? '-' : ''}RM ${(cents.abs() / 100).toStringAsFixed(2)}';

class E555ItemTotal {
  final String name;
  int quantity = 0;
  int cents = 0;
  E555ItemTotal(this.name);
}

List<E555ItemTotal> e555GroupItems(Iterable<Map<String, dynamic>> rows) {
  final groups = <String, E555ItemTotal>{};
  for (final row in rows) {
    final item = E555ItemLabel.fromRecord(row);
    final key = item.name.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final entry = groups.putIfAbsent(key, () => E555ItemTotal(item.name));
    entry.quantity += item.quantity;
    entry.cents += e555Cents(row);
  }
  return groups.values.toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}
