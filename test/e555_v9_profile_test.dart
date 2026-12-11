import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../lib/data/e555_preferences.dart';
import '../lib/custom_code/widgets/e555_profile_form.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final prefs = E555Preferences.instance;
  Future<void> initialize([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    await prefs.initialize();
  }
  test('Unnamed profile has generic greeting, old preferences survive', () async {
    await initialize({'e555_font_size': 22.0, 'e555_appearance': 'dark', 'e555_payment': 'QR'});
    expect(prefs.hasUserName, isFalse);
    expect(prefs.userName, isEmpty);
    expect(prefs.greeting, 'Selamat Datang!');
    expect(prefs.pdfUserName, isNull);
    await prefs.setUserName('  Ahmad   Ali  ');
    expect(prefs.hasUserName, isTrue);
    expect(prefs.userName, 'Ahmad Ali');
    expect(prefs.greeting, 'Hai, Ahmad Ali!');
    expect(prefs.fontSize, 22);
    expect(prefs.darkMode, isTrue);
    expect(prefs.payment, 'QR');
  });
  test('Name change persists on reinitialization and notifies UI', () async {
    await initialize({E555Preferences.profileKey: 'Hamirul'});
    int calls = 0;
    void listener() { calls++; }
    prefs.addListener(listener);
    try { await prefs.setUserName('Mirul'); } finally { prefs.removeListener(listener); }
    expect(calls, 1);
    await prefs.initialize();
    expect(prefs.userName, 'Mirul');
    expect(prefs.hasUserName, isTrue);
    expect(prefs.pdfUserName, 'Mirul');
  });
  test('Clear name removes persisted profile and PDF name', () async {
    await initialize({E555Preferences.profileKey: 'Hamirul'});
    await prefs.clearUserName();
    await prefs.initialize();
    expect(prefs.userName, isEmpty);
    expect(prefs.greeting, 'Selamat Datang!');
    expect(prefs.pdfUserName, isNull);
    expect(prefs.hasUserName, isFalse);
    expect((await SharedPreferences.getInstance()).containsKey(E555Preferences.profileKey), isFalse);
  });
  test('Reject invalid input without changing stored name', () async {
    await initialize({E555Preferences.profileKey: 'Hamirul'});
    for (final input in [List.filled(41, 'a').join(), 'A\u0000B', 'A\u202EB']) {
      await expectLater(prefs.setUserName(input), throwsArgumentError);
    }
    await prefs.initialize();
    expect(prefs.userName, 'Hamirul');
  });
  test('Unicode name kept in UI; unsupported built-in PDF glyphs omitted', () async {
    await initialize();
    await prefs.setUserName('阿明');
    expect(prefs.userName, '阿明');
    expect(prefs.pdfUserName, isNull);
  });
  testWidgets('Settings editor begins empty and saves optional name', (tester) async {
    await initialize();
    int saved = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: E555ProfileForm(onSaved: () { saved++; }),
    ))));
    expect(tester.widget<TextFormField>(find.byKey(const ValueKey('e555_profile_name_input'))).controller!.text, isEmpty);
    expect(find.byKey(const ValueKey('e555_profile_clear')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('e555_profile_name_input')), 'Mirul');
    await tester.ensureVisible(find.byKey(const ValueKey('e555_profile_save')));
    await tester.tap(find.byKey(const ValueKey('e555_profile_save')));
    await tester.pumpAndSettle();
    expect(prefs.userName, 'Mirul');
    expect(saved, 1);
  });
  testWidgets('Padam Nama removes name from Settings editor', (tester) async {
    await initialize({E555Preferences.profileKey: 'Hamirul'});
    int saved = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: E555ProfileForm(onSaved: () { saved++; }),
    ))));
    await tester.ensureVisible(find.byKey(const ValueKey('e555_profile_clear')));
    await tester.tap(find.byKey(const ValueKey('e555_profile_clear')));
    await tester.pumpAndSettle();
    expect(prefs.userName, isEmpty);
    expect(prefs.greeting, 'Selamat Datang!');
    expect(prefs.pdfUserName, isNull);
    expect(prefs.hasUserName, isFalse);
    expect(saved, 1);
  });
  test('Saving a blank name clears a saved name', () async {
    await initialize({E555Preferences.profileKey: 'Hamirul'});
    await prefs.setUserName('   ');
    await prefs.initialize();
    expect(prefs.hasUserName, isFalse);
    expect(prefs.greeting, 'Selamat Datang!');
    expect(prefs.pdfUserName, isNull);
  });
  testWidgets('Edit cancel does not mutate stored profile', (tester) async {
    await initialize({E555Preferences.profileKey: 'Hamirul'});
    int cancelled = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: E555ProfileForm(onSaved: () {}, onCancel: () { cancelled++; }),
    ))));
    await tester.enterText(find.byKey(const ValueKey('e555_profile_name_input')), 'Other');
    await tester.ensureVisible(find.text('BATAL'));
    await tester.tap(find.text('BATAL'));
    await tester.pumpAndSettle();
    expect(cancelled, 1);
    expect(prefs.userName, 'Hamirul');
  });
}
