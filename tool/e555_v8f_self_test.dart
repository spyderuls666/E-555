import 'dart:typed_data';
import '../lib/data/e555_voice_parser.dart';
import '../lib/data/e555_audio_frontend.dart';

// Run: dart run tool/e555_v8f_self_test.dart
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
    return r.length == 2 && parser.validRecord(r[0]) && !parser.validRecord(r[1]) && r[0]['amount'] == 5 && r[1]['amount'] == 10;
  });
  test('Actual log: spoken five hundred vs RM500', () {
    final r = reconcile('Jual 100 burger ayam, lima ratus tunai.', 'Jual 100 burger ayam, RM500 tunai.').single;
    return r['quantity'] == 100 && r['amount'] == 500 && r['name'] == 'Burger Ayam' && parser.validRecord(r);
  });
  test('Actual log: redundant RM16 ringgit', () {
    final r = reconcile('Jual matcha latte dua cawan, enam belas ringgit QR.', 'Jual matcha latte dua cawan, RM16 ringgit QR.').single;
    return r['quantity'] == 2 && r['amount'] == 16 && parser.validRecord(r);
  });
  test('Actual log: glued classifier duacawan', () {
    final r = reconcile('Jual matcha latte duacawan enam belas ringgit QR.', 'Jual matcha latte dua cawan RM16 QR.').single;
    return r['quantity'] == 2 && r['name'] == 'Matcha Latte' && parser.validRecord(r);
  });
  test('Missing RM on first of three records no longer merges all', () {
    final r = reconcile('Jual 100 burger ayam, 500 tunai. Jual matcha latte 2, RM16 QR, dan jual burger ayam 3, RM15 tunai.', 'Jual 100 burger ayam, RM500 tunai. Jual matcha latte 2, RM16 QR, dan jual burger ayam 3, RM15 tunai.');
    return r.length == 3 && r.every(parser.validRecord) && r[0]['amount'] == 500 && r[2]['amount'] == 15;
  });
  test('Name disagreement prefers recognized catalogue spelling with review', () {
    final r = reconcile('Jual matcha latte dua RM16 QR.', 'Jual macha latih dua RM16 QR.').single;
    return r['name'] == 'Matcha Latte' && r['amount'] == 16 && r['quantity'] == 2 && !parser.validRecord(r);
  });
  test('A missing amount remains explicitly flagged, preserves good final candidate', () {
    final r = reconcile('Jual 100 burger ayam tunai.', 'Jual seratus burger ayam RM500 tunai.').single;
    return r['amount'] == 500 && r['quantity'] == 100 && r['name'] == 'Burger Ayam' && !parser.validRecord(r);
  });
  test('RM315 versus explicit RM15 cannot be silently saved', () {
    final r = reconcile('Jual burger ayam tiga RM15 tunai.', 'Jual burger ayam RM315 tunai.').single;
    return r['amount'] == 0 && r['quantity'] == 0 && !parser.validRecord(r);
  });
  test('Unmatched candidate preserves values but blocks saving', () {
    final r = reconcile('Jual nasi lemak RM5 tunai.', 'Jual nasi lemak RM5 tunai. Jual burger ayam RM15 QR.');
    return r.length == 2 && parser.validRecord(r.first) && !parser.validRecord(r.last) && r.last['amount'] == 15;
  });
  test('Silence is not voiced and remains zero', () {
    final f = E555AudioFrontend().process(Float32List(1600));
    return !f.voiced && f.rms == 0 && f.samples.every((x) => x == 0);
  });
  test('Quiet voiced samples receive bounded gain', () {
    final front = E555AudioFrontend();
    final input = Float32List.fromList(List.generate(1600, (i) => i.isEven ? 0.006 : -0.006));
    // Higher peak than RMS, as expected for speech rather than a square wave.
    input[0] = 0.02;
    final f = front.process(input);
    return f.voiced && f.gain > 1 && f.gain <= 8 && f.samples.every((x) => x.abs() <= 0.921);
  });
  test('Raw clipping is counted and output remains bounded', () {
    final f = E555AudioFrontend().process(Float32List.fromList([1, -1, 0.2, -0.2]));
    return f.clipped == 2 && f.peak == 1 && f.samples.every((x) => x.abs() <= 0.921);
  });
  print('E-555 V8F: $passed transcript checks passed.');
}
