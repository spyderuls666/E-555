import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// App-wide preferences, separate from transactional data.
class E555Preferences extends ChangeNotifier {
  E555Preferences._();
  static final instance = E555Preferences._();
  late SharedPreferences _prefs;
  double fontSize = 16;
  bool textToSpeech = true;
  // One persisted mode avoids contradictory switches. Migrate the V7B flag.
  String _appearance = 'normal';
  bool get highContrast => _appearance == 'contrast';
  bool get darkMode => _appearance == 'dark';
  bool keepAwake = false;
  bool autoDraft = false;
  String payment = 'Tunai';
  static const profileKey = 'e555_profile_name';
  static const maxNameLength = 40;
  String? _profileName;
  bool get hasUserName => _profileName != null;
  String get userName => _profileName ?? '';
  String get greeting => hasUserName ? 'Hai, $userName!' : 'Selamat Datang!';

  // Preserve spelling and case, collapse whitespace, reject control characters.
  static String normalizeName(String value) => value.trim().replaceAll(RegExp(r'\s+'), ' ');
  static String? validateName(String value) {
    final name = normalizeName(value);
    if (name.runes.length > maxNameLength) return 'Nama maksimum 40 aksara.';
    if (RegExp(r'[\x00-\x1F\x7F-\x9F\u202A-\u202E\u2066-\u2069]').hasMatch(name)) {
      return 'Nama mengandungi aksara yang tidak sah.';
    }
    return null;
  }

  Future<void> setUserName(String value) async {
    final name = normalizeName(value);
    final error = validateName(name);
    if (error != null) throw ArgumentError(error);
    if (name.isEmpty) {
      await clearUserName();
      return;
    }
    if (!await _prefs.setString(profileKey, name)) {
      throw StateError('Gagal menyimpan nama pengguna');
    }
    _profileName = name;
    notifyListeners();
  }

  Future<void> clearUserName() async {
    if (!await _prefs.remove(profileKey)) {
      throw StateError('Gagal memadam nama pengguna');
    }
    _profileName = null;
    notifyListeners();
  }

  // The current PDF uses built-in Latin fonts. Do not emit unsupported glyphs.
  // Keep the full name in the app; omit the optional PDF name if necessary.
  String? get pdfUserName => hasUserName && userName.runes.every((c) => c >= 32 && c <= 126)
      ? userName : null;
  double get scale => fontSize / 16;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    fontSize = (_prefs.getDouble('e555_font_size') ?? 16).clamp(16, 22).toDouble();
    textToSpeech = _prefs.getBool('e555_tts') ?? true;
    final savedAppearance = _prefs.getString('e555_appearance');
    _appearance = ['normal', 'contrast', 'dark'].contains(savedAppearance)
        ? savedAppearance!
        : ((_prefs.getBool('e555_high_contrast') ?? false) ? 'contrast' : 'normal');
    autoDraft = _prefs.getBool('e555_auto_draft') ?? false;
    keepAwake = _prefs.getBool('e555_awake') ?? false;
    payment = _prefs.getString('e555_payment') == 'QR' ? 'QR' : 'Tunai';
    final savedName = _prefs.getString(profileKey);
    _profileName = savedName != null && normalizeName(savedName).isNotEmpty && validateName(savedName) == null
        ? normalizeName(savedName) : null;
    await restoreAwake();
  }

  Future<void> restoreAwake() async {
    try {
      await WakelockPlus.toggle(enable: keepAwake);
    } catch (e) {
      debugPrint('E-555 keep awake unavailable: $e');
    }
  }

  Future<void> setFontSize(double value) async {
    final next = value.clamp(16, 22).toDouble();
    if (!await _prefs.setDouble('e555_font_size', next)) {
      throw StateError('Gagal menyimpan saiz teks');
    }
    fontSize = next;
    notifyListeners();
  }

  Future<void> _setAppearance(String value) async {
    if (value == _appearance) return;
    if (!await _prefs.setString('e555_appearance', value)) {
      throw StateError('Gagal menyimpan tema paparan');
    }
    _appearance = value;
    notifyListeners();
  }

  Future<void> setHighContrast(bool value) =>
      _setAppearance(value ? 'contrast' : highContrast ? 'normal' : _appearance);

  Future<void> setDarkMode(bool value) =>
      _setAppearance(value ? 'dark' : darkMode ? 'normal' : _appearance);

  Future<void> setTextToSpeech(bool value) async {
    if (!await _prefs.setBool('e555_tts', value)) {
      throw StateError('Gagal menyimpan teks-ke-suara');
    }
    textToSpeech = value;
    notifyListeners();
  }

  Future<void> setKeepAwake(bool value) async {
    await WakelockPlus.toggle(enable: value);
    try {
      if (!await _prefs.setBool('e555_awake', value)) {
        throw StateError('Gagal menyimpan tetapan skrin');
      }
    } catch (_) {
      await WakelockPlus.toggle(enable: keepAwake);
      rethrow;
    }
    keepAwake = value;
    notifyListeners();
  }

  Future<void> setAutoDraft(bool value) async {
    if (!await _prefs.setBool('e555_auto_draft', value)) throw StateError('Gagal menyimpan tetapan draf');
    autoDraft = value;
    notifyListeners();
  }

  Future<void> setPayment(String value) async {
    if (!['Tunai', 'QR'].contains(value)) throw ArgumentError('Kaedah bayaran tidak sah');
    if (!await _prefs.setString('e555_payment', value)) {
      throw StateError('Gagal menyimpan kaedah bayaran');
    }
    payment = value;
    notifyListeners();
  }
}
