import '../lib/data/e555_voice_parser.dart';

// Run: dart run tool/e555_v8e_self_test.dart
// Exercises transcript parsing, not audio recognition or Flutter UI.
void main() {
  final parser = E555VoiceParser(vocabulary: ['Matcha Latte', 'Iced Latte', 'Nasi Lemak', 'Burger Ayam', 'Minyak Paket']);
  int passed = 0;
  void test(String name, bool Function() body) {
    if (!body()) throw StateError('FAIL: $name');
    passed++;
    print('PASS: $name');
  }
  Map<String, dynamic> one(String text) => parser.drafts(text).single;
  List<Map<String, dynamic>> reconcile(String live, String end, {bool fallback = false}) =>
      parser.reconcileDrafts(parser.drafts(live), parser.drafts(end), end, fallback: fallback);
  test('BM and default quantity 1', () {
    final r = one('Jual nasi lemak lima ringgit tunai.');
    return r['name'] == 'Nasi Lemak' && r['quantity'] == 1 && r['amount'] == 5 && r['payment'] == 'Tunai' && parser.validRecord(r);
  });
  test('BM + BI / quantity classifier / QR', () {
    final r = one('Jual matcha latte dua cawan RM16 Q-R.');
    return r['name'] == 'Matcha Latte' && r['quantity'] == 2 && r['amount'] == 16 && r['payment'] == 'QR';
  });
  test('English numbers and units', () {
    final r = one('Jual two cups iced latte twenty ringgit cash.');
    return r['name'] == 'Iced Latte' && r['quantity'] == 2 && r['amount'] == 20 && r['payment'] == 'Tunai';
  });
  test('Modal and decimal sen', () {
    final r = one('Beli minyak paket tiga ringgit lima puluh sen QR.');
    return r['name'] == 'Minyak Paket' && r['type'] == 'Modal' && r['amount'] == 3.5 && r['payment'] == 'QR';
  });
  test('Multi transaction separation', () {
    final r = parser.drafts('Jual matcha latte dua RM16 QR dan jual burger ayam tiga RM15 tunai.');
    return r.length == 2 && r[0]['amount'] == 16 && r[0]['quantity'] == 2 && r[1]['amount'] == 15 && r[1]['quantity'] == 3;
  });
  test('Missing RM does not become money', () {
    final r = one('Jual matcha latte dua cawan 16 QR.');
    return r['quantity'] == 2 && r['amount'] == 0 && !parser.validRecord(r);
  });
  test('Matching numeric hint corroborates explicit final price', () {
    final r = reconcile('Jual matcha latte dua cawan 16 QR.', 'Jual matcha latte dua cawan RM16 QR.').single;
    return r['amount'] == 16 && r['quantity'] == 2 && parser.validRecord(r);
  });
  test('Actual V8D RM315 conflict is blocked', () {
    final r = reconcile('Jual macha latih, RM16 QR dan jual burger ayam 3 tunai.', 'Jual macha latih RM16 QR dan jual burger ayam RM315 tunai.');
    return r.length == 2 && r[1]['amount'] == 0 && r[1]['quantity'] == 0 && !parser.validRecord(r[1]);
  });
  test('Actual V8D 10 vs 100 conflict is blocked', () {
    final r = reconcile('Jual 10 burger ayam, 500 tunai.', 'Jual 100 burger ayam, RM500 tunai.').single;
    return r['quantity'] == 0 && r['amount'] == 500 && !parser.validRecord(r);
  });
  test('Name suggestion without silent substitution', () {
    final r = reconcile('Jual Macha latih, dua cawan 16 QR.', 'Jual macha lante, dua cawan RM16 QR.').single;
    return r['name'] == 'Macha Lante' && (r['_suggestions'] as List).contains('Matcha Latte') && !parser.validRecord(r);
  });
  test('Orphan fragments and silence do not create a record', () =>
      parser.drafts('QR.').isEmpty && parser.drafts('RM3').isEmpty && parser.drafts('Gagal.').isEmpty && parser.drafts('').isEmpty);
  test('Conflicting payment is blocked', () {
    final r = reconcile('Jual nasi lemak RM5 tunai.', 'Jual nasi lemak RM5 QR.').single;
    return r['payment'] == '' && !parser.validRecord(r);
  });
  test('Final fallback requires explicit correction', () {
    final r = reconcile('Jual nasi lemak RM5 tunai.', 'Jual nasi lemak RM5 tunai.', fallback: true).single;
    return r['amount'] == 0 && !parser.validRecord(r);
  });
  test('Different segmentation is not concatenated or silently saved', () {
    final r = reconcile('Jual nasi lemak RM5 tunai dan jual burger ayam RM10 QR.', 'Jual nasi lemak RM5 tunai.');
    return r.length == 2 && r.every((v) => !parser.validRecord(v));
  });
  print('E-555 V8E: $passed transcript checks passed.');
}
