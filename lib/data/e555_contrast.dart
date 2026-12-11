import 'package:flutter/material.dart';
import 'e555_preferences.dart';

/// All three appearances share the original layout. Dark semantic text and
/// filled controls use separate colors so white labels remain readable.
class E555Contrast {
  static bool get enabled => E555Preferences.instance.highContrast;
  static bool get dark => E555Preferences.instance.darkMode;
  static Color resolve(Color normal, Color contrast, [Color? night]) =>
      dark ? (night ?? normal) : enabled ? contrast : normal;
  static Color get background => resolve(const Color(0xFFFFE655), const Color(0xFFE5D69C), const Color(0xFF171717));
  static Color get surface => resolve(const Color(0xFFF5F5F5), Colors.white, const Color(0xFF262626));
  static Color get whiteSurface => resolve(Colors.white, Colors.white, const Color(0xFF262626));
  static Color get text => dark ? const Color(0xFFF5F5F5) : Colors.black;
  static Color get secondaryText => dark ? const Color(0xFFE0E0E0) : Colors.black87;
  static Color get disabledText => dark ? const Color(0xFF9CA3AF) : Colors.black38;
  static Color get accent => dark ? const Color(0xFFFFE655) : background;
  static Color get green => resolve(const Color(0xFF16803A), const Color(0xFF07582C), const Color(0xFF86EFAC));
  static Color get greenFill => dark ? const Color(0xFF166534) : green;
  static Color get brown => resolve(const Color(0xFF965C09), const Color(0xFF643900), const Color(0xFFFCD34D));
  static Color get brownFill => dark ? const Color(0xFF854D0E) : brown;
  static Color get red => resolve(const Color(0xFFB91C1C), const Color(0xFF8A1111), const Color(0xFFFCA5A5));
  static Color get redFill => dark ? const Color(0xFF991B1B) : red;
  static Color get mic => resolve(const Color(0xFF777777), const Color(0xFF333333), const Color(0xFF444444));
  static Color get muted => resolve(Colors.black54, Colors.black87, const Color(0xFFBDBDBD));
  static Color get border => resolve(Colors.black26, const Color(0xFF444444), const Color(0xFF707070));
  static Border? get cardBorder => (enabled || dark) ? Border.all(color: dark ? border : const Color(0xFF333333), width: 1.5) : null;
  static BorderSide get fieldBorder => (enabled || dark) ? BorderSide(color: dark ? border : const Color(0xFF333333), width: 1.5) : BorderSide.none;
  static Color get divider => resolve(const Color(0xFFBDBDBD), const Color(0xFF444444), const Color(0xFF707070));
}
