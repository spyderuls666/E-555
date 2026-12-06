// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:go_router/go_router.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const yellow = Color(0xFFFFE655);
  static const green = Color(0xFF16803A);

  bool darkMode = false;
  bool highContrast = false;
  bool textToSpeech = true;
  bool keepAwake = false;
  bool reminder = false;
  bool autoSave = true;

  double fontSize = 16;
  String payment = 'Tunai';

  TimeOfDay reminderTime = const TimeOfDay(hour: 22, minute: 0);

  Text txt(
    String value, {
    double size = 16,
    bool bold = false,
    Color color = Colors.black,
  }) {
    return Text(
      value,
      style: TextStyle(
        fontSize: size,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        color: color,
      ),
    );
  }

  Widget section(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          txt(title, size: 18, bold: true),
          const Divider(),
          ...children,
        ],
      ),
    );
  }

  Widget settingSwitch(
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: txt(title, size: 15, bold: true),
      value: value,
      onChanged: onChanged,
      activeColor: green,
    );
  }

  Future<void> chooseTime() async {
    final result = await showTimePicker(
      context: context,
      initialTime: reminderTime,
    );

    if (mounted && result != null) {
      setState(() => reminderTime = result);
    }
  }

  void deleteNotice() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Padam Semua Rekod'),
        content: const Text(
          'Ini ialah mod demo. '
          'Tiada transaksi sebenar dipadam.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('TUTUP'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final darkPreview = darkMode || highContrast;

    return Container(
      width: widget.width ?? double.infinity,
      height: widget.height ?? double.infinity,
      color: yellow,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white,
                        child: Icon(
                          Icons.person_outline,
                          size: 30,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            txt(
                              'Pak Razak',
                              size: 23,
                              bold: true,
                            ),
                            txt('Tetapan', size: 15),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  txt(
                    'Pratonton tetapan • belum digunakan '
                    'pada seluruh aplikasi',
                    size: 13,
                  ),
                  const SizedBox(height: 14),
                  section(
                    'Paparan & Kebolehcapaian',
                    [
                      settingSwitch(
                        'Mod Gelap',
                        darkMode,
                        (v) => setState(() => darkMode = v),
                      ),
                      txt('Saiz Teks', bold: true),
                      Row(
                        children: [
                          txt('Aa', size: 12),
                          Expanded(
                            child: Slider(
                              value: fontSize,
                              min: 14,
                              max: 28,
                              divisions: 7,
                              label: fontSize.round().toString(),
                              activeColor: green,
                              onChanged: (v) => setState(
                                () => fontSize = v,
                              ),
                            ),
                          ),
                          txt('Aa', size: 24),
                        ],
                      ),
                      settingSwitch(
                        'Kontras Tinggi (Anti-Silau)',
                        highContrast,
                        (v) => setState(
                          () => highContrast = v,
                        ),
                      ),
                      settingSwitch(
                        'Teks-ke-Suara',
                        textToSpeech,
                        (v) => setState(
                          () => textToSpeech = v,
                        ),
                      ),
                      settingSwitch(
                        'Kekal Skrin Hidup',
                        keepAwake,
                        (v) => setState(() => keepAwake = v),
                      ),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: darkPreview
                              ? Colors.black
                              : const Color(0xFFF2F2F2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Contoh saiz teks',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: highContrast
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: darkPreview ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                  section(
                    'Bahasa',
                    [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: txt('Melayu'),
                        trailing: const Icon(
                          Icons.language,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                  section(
                    'Tetapan Transaksi & Gerai',
                    [
                      txt(
                        'Kaedah Bayaran Utama',
                        bold: true,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: ['Tunai', 'QR'].map((v) {
                          final active = payment == v;

                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: ElevatedButton(
                                onPressed: () => setState(
                                  () => payment = v,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      active ? green : const Color(0xFFDDDDDD),
                                  foregroundColor:
                                      active ? Colors.white : Colors.black,
                                  elevation: 0,
                                  minimumSize: const Size(0, 44),
                                ),
                                child: Text(v),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      settingSwitch(
                        'Peringatan Tutup Kedai Harian',
                        reminder,
                        (v) => setState(() => reminder = v),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        onTap: chooseTime,
                        title: txt('Masa Peringatan'),
                        subtitle: txt(
                          reminderTime.format(context),
                          size: 14,
                        ),
                        trailing: const Icon(
                          Icons.access_time,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                  section(
                    'Data & Storan',
                    [
                      settingSwitch(
                        'Simpan Rekod Secara Automatik',
                        autoSave,
                        (v) => setState(() => autoSave = v),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        onTap: deleteNotice,
                        title: txt(
                          'Padam Semua Rekod',
                          color: Colors.red.shade800,
                          bold: true,
                        ),
                        trailing: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      GoRouter.of(context).go('/panduanPage');
                    },
                    icon: const Icon(Icons.help_outline),
                    label: const Text('PANDUAN PENGGUNA'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          const E555NavBar(
            width: double.infinity,
            height: 66,
            activeIndex: 3,
          ),
        ],
      ),
    );
  }
}

// Set your widget name, define your parameter, and then add the
// boilerplate code using the `</>` button on the right!
