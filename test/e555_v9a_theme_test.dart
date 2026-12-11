import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../lib/data/e555_preferences.dart';
import '../lib/data/e555_contrast.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final prefs = E555Preferences.instance;
  Future<void> initialize(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    await prefs.initialize();
  }
  test('legacy anti-glare migrates without losing other preferences', () async {
    await initialize({'e555_high_contrast': true, 'e555_font_size': 22.0,
      'e555_payment': 'QR', 'e555_tts': false});
    expect(prefs.highContrast, isTrue);
    expect(prefs.darkMode, isFalse);
    expect(prefs.fontSize, 22);
    expect(prefs.payment, 'QR');
    expect(prefs.textToSpeech, isFalse);
    expect(E555Contrast.background, const Color(0xFFE5D69C));
  });
  test('normal, dark and anti-glare are mutually exclusive', () async {
    await initialize({});
    expect(E555Contrast.background, const Color(0xFFFFE655));
    await prefs.setDarkMode(true);
    expect(prefs.darkMode, isTrue);
    expect(prefs.highContrast, isFalse);
    await prefs.setHighContrast(true);
    expect(prefs.darkMode, isFalse);
    expect(prefs.highContrast, isTrue);
    await prefs.setHighContrast(false);
    expect(prefs.darkMode || prefs.highContrast, isFalse);
    await prefs.setDarkMode(true);
    await prefs.setDarkMode(false);
    expect(prefs.darkMode || prefs.highContrast, isFalse);
  });
  test('dark mode persists after reinitialization', () async {
    await initialize({'e555_font_size': 22.0, 'e555_payment': 'QR'});
    await prefs.setDarkMode(true);
    await prefs.initialize();
    expect(prefs.darkMode, isTrue);
    expect(prefs.fontSize, 22);
    expect(prefs.payment, 'QR');
    final storage = await SharedPreferences.getInstance();
    expect(storage.getString('e555_appearance'), 'dark');
  });
  test('dark palette text and filled controls meet 4.5:1 target', () async {
    await initialize({'e555_appearance': 'dark'});
    for (final color in [E555Contrast.text, E555Contrast.secondaryText,
      E555Contrast.muted, E555Contrast.green, E555Contrast.brown, E555Contrast.red]) {
      expect(contrast(color, E555Contrast.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(color, E555Contrast.background), greaterThanOrEqualTo(4.5));
    }
    for (final fill in [E555Contrast.greenFill, E555Contrast.brownFill,
      E555Contrast.redFill, E555Contrast.mic]) {
      expect(contrast(Colors.white, fill), greaterThanOrEqualTo(4.5));
    }
    expect(contrast(const Color(0xFF171717), E555Contrast.accent), greaterThanOrEqualTo(4.5));
  });
}
