// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart';
import 'package:flutter/material.dart' hide RepeatMode;
import '/data/e555_contrast.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:typed_data' show BytesBuilder;
import '/data/e555_database.dart';
import '/data/e555_backup_codec.dart';
import 'package:file_picker/file_picker.dart';
import '/data/e555_preferences.dart';
import '/custom_code/widgets/e555_profile_form.dart';
import '/data/e555_closing_reminder.dart';
import 'package:go_router/go_router.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.width, this.height});
  final double? width;
  final double? height;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  static Color get yellow => E555Contrast.background;
  static Color get green => E555Contrast.green;
  final prefs = E555Preferences.instance;
  bool busy = false;
  double? draftSize;
  E555ReminderStatus? reminder;
  bool reminderLoading = true;
  bool reminderUnavailable = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refreshReminder();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !busy) refreshReminder();
  }

  Future<void> refreshReminder() async {
    try {
      final next = await E555ClosingReminder.status();
      if (mounted && !busy) setState(() { reminder = next; reminderLoading = false; reminderUnavailable = false; });
    } catch (e) {
      debugPrint('E-555 V9B reminder status: $e');
      if (mounted && !busy) setState(() { reminderLoading = false; reminderUnavailable = true; });
    }
  }

  String timeLabel(int hour, int minute) => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  void updateReminder(E555ReminderStatus next) {
    if (mounted) setState(() { reminder = next; reminderLoading = false; reminderUnavailable = false; });
  }

  Future<bool> allowReminder() async {
    if (await E555ClosingReminder.requestPermission()) return true;
    updateReminder(await E555ClosingReminder.status());
    message('Benarkan notifikasi E-555 dalam Tetapan Android.', error: true);
    return false;
  }

  Future<void> toggleReminder(bool value) => change(() async {
    final current = reminder;
    if (current == null) return;
    if (value && !await allowReminder()) return;
    final next = await E555ClosingReminder.configure(value, current.hour, current.minute);
    updateReminder(next);
    message(!value ? 'Peringatan harian dibatalkan.' : next.exactScheduled
      ? 'Peringatan tepat masa dijadualkan.'
      : 'Peringatan biasa dijadualkan. Benarkan peringatan tepat masa di bawah.');
  });

  Future<void> pickReminderTime() async {
    final current = reminder;
    if (busy || current == null) return;
    final picked = await showTimePicker(context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: 'PILIH MASA TUTUP KEDAI', cancelText: 'BATAL', confirmText: 'SIMPAN',
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!));
    if (!mounted || picked == null) return;
    await change(() async {
      if (current.enabled && !await allowReminder()) return;
      updateReminder(await E555ClosingReminder.configure(current.enabled, picked.hour, picked.minute));
      message(current.enabled ? 'Masa peringatan dikemas kini.' : 'Masa disimpan. Aktifkan peringatan untuk menjadualkannya.');
    });
  }

  String get reminderSubtitle {
    final current = reminder;
    if (reminderLoading) return 'Memuatkan tetapan...';
    if (reminderUnavailable || current == null) return 'Peringatan tidak tersedia. Cuba buka semula aplikasi.';
    if (!current.enabled) return 'Belum dijadualkan';
    if (!current.allowed) return 'Notifikasi disekat oleh Android.';
    if (current.next == null) return 'Jadual belum tersedia. Aktifkan semula.';
    final next = current.next!;
    final mode = current.exactScheduled ? 'Tepat masa' : 'Biasa (mungkin lewat)';
    return '$mode • Setiap hari\nSeterusnya: ${next.day}/${next.month}/${next.year} ${timeLabel(next.hour, next.minute)}';
  }

  Future<void> testReminder() => change(() async {
    if (!await allowReminder()) return;
    final sent = await E555ClosingReminder.test();
    updateReminder(await E555ClosingReminder.status());
    message(sent ? 'Notifikasi ujian dihantar. Semak panel notifikasi.' : 'Notifikasi ujian disekat.', error: !sent);
  });

  void message(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text), backgroundColor: error ? (E555Contrast.dark ? E555Contrast.redFill : Colors.red.shade800) : E555Contrast.greenFill,
    ));
  }

  Future<void> change(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      debugPrint('E-555 settings error: $e');
      message('Tetapan gagal dikemas kini. Sila cuba lagi.', error: true);
    } finally {
      if (mounted) setState(() { busy = false; draftSize = null; });
    }
  }

  Text txt(String value, {double size = 16, bool bold = false, Color? color}) =>
      Text(value, style: TextStyle(fontSize: size, color: color ?? E555Contrast.text,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal));

  Widget section(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: E555Contrast.whiteSurface, borderRadius: BorderRadius.circular(12),
      border: Border.all(color: E555Contrast.border, width: E555Contrast.enabled ? 1.5 : 1)),
    child: Material(type: MaterialType.transparency, child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [txt(title, size: 18, bold: true), const Divider(), ...children],
    )),
  );

  Widget settingSwitch(String title, bool value, ValueChanged<bool>? action, {String? subtitle}) => SwitchListTile(
    contentPadding: EdgeInsets.zero, title: txt(title, size: 15, bold: true),
    subtitle: subtitle == null ? null : txt(subtitle, size: 12, color: E555Contrast.muted),
    value: value, onChanged: busy ? null : action, activeThumbColor: green,
  );

  Future<bool> backupRecords() async {
    final rows = await E555Database.instance.backupRows();
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final bytes = E555BackupCodec.encode(rows);
    E555BackupCodec.decode(bytes); // Verify that the exported snapshot is restorable.
    final saved = await FilePicker.saveFile(fileName: 'E555_Sandaran_$stamp.json',
      bytes: bytes, mimeType: 'application/json', dialogTitle: 'Simpan Sandaran E-555');
    if (saved == null) { message('Sandaran dibatalkan.'); return false; }
    message('${rows.length} rekod disandarkan. Simpan fail ini dengan selamat.');
    return true;
  }

  Future<void> restoreRecords() => change(() async {
    final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json'], dialogTitle: 'Pilih Sandaran E-555');
    if (picked == null || !mounted) return;
    const maxBackupBytes = 20 * 1024 * 1024;
    final List<Map<String, Object?>> rows;
    try {
      final reportedLength = await picked.length();
      if (reportedLength != null && reportedLength > maxBackupBytes) {
        message('Fail terlalu besar.', error: true);
        return;
      }
      // Bound the actual bytes too, even if the provider reports no length.
      final buffer = BytesBuilder(copy: false);
      await for (final chunk in picked.readAsByteStream()) {
        if (!mounted) return;
        if (chunk.length > maxBackupBytes - buffer.length) {
          message('Fail terlalu besar.', error: true);
          return;
        }
        buffer.add(chunk);
      }
      rows = E555BackupCodec.decode(buffer.takeBytes());
    } catch (e) {
      message('Fail sandaran tidak sah. Rekod asal tidak diubah.', error: true);
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Pulihkan sandaran?'),
      content: Text('${rows.length} transaksi akan menggantikan SEMUA rekod semasa. Draf belum disahkan akan dibuang. Simpan sandaran rekod semasa dahulu.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('BATAL')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SANDAR & PULIHKAN'))],
    ));
    if (confirmed != true || !mounted || !await backupRecords()) return;
    if (!mounted) return;
    await E555Database.instance.replaceBackupRows(rows);
    FFAppState().update(() {});
    message('${rows.length} rekod berjaya dipulihkan.');
  });

  Future<void> toggleAutoDraft(bool value) => change(() async {
    if (!value) {
      final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Matikan simpan draf?'), content: const Text('Draf manual dan suara yang belum disimpan akan dibuang.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('BATAL')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('MATIKAN'))],
      ));
      if (confirmed != true || !mounted) return;
      await E555Database.instance.clearDrafts();
    }
    await prefs.setAutoDraft(value);
  });

  Future<void> editProfile() async {
    if (busy) return;
    final saved = await showDialog<bool>(context: context, barrierDismissible: false,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(padding: const EdgeInsets.all(20),
          child: E555ProfileForm(
            onSaved: () => Navigator.of(ctx).pop(true),
            onCancel: () => Navigator.of(ctx).pop(false)),
        ),
      ));
    if (mounted && saved == true) {
      setState(() {});
      message(prefs.hasUserName ? 'Nama pengguna berjaya dikemas kini.' : 'Nama pengguna telah dipadam.');
    }
  }

  Future<void> deleteRecords() async {
    if (busy) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Padam semua rekod?'),
      content: const Text('Semua transaksi jualan dan modal akan dipadam daripada aplikasi. Sandaran wajib dibuat sebelum pemadaman. Draf juga akan dibuang. Fail PDF tidak dipadam.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('BATAL')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), style: TextButton.styleFrom(foregroundColor: E555Contrast.dark ? E555Contrast.red : Colors.red.shade800), child: const Text('TERUSKAN'))],
    ));
    if (!mounted || confirmed != true) return;
    final finalConfirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Pengesahan terakhir'),
      content: const Text('Adakah anda pasti mahu memadam semua transaksi?'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('KEKALKAN REKOD')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), style: TextButton.styleFrom(foregroundColor: E555Contrast.dark ? E555Contrast.red : Colors.red.shade800), child: const Text('SANDAR & PADAM'))],
    ));
    if (!mounted || finalConfirm != true) return;
    await change(() async {
      if (!await backupRecords() || !mounted) return;
      final count = await E555Database.instance.deleteAllTransactions();
      FFAppState().update(() {});
      message('$count rekod berjaya dipadam.');
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Container(
    width: widget.width ?? double.infinity, height: widget.height ?? double.infinity, color: yellow,
    child: Column(children: [Expanded(child: SingleChildScrollView(
      padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [CircleAvatar(radius: 26, backgroundColor: E555Contrast.whiteSurface,
          child: Icon(Icons.person_outline, size: 30, color: E555Contrast.text)), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [txt(prefs.hasUserName ? prefs.userName : 'Tetapan', size: 23, bold: true), txt(prefs.hasUserName ? 'Tetapan' : 'E-555', size: 15)]))]),
        const SizedBox(height: 14),
        section('Profil Pengguna', [
          ListTile(contentPadding: EdgeInsets.zero,
            title: txt('Nama Panggilan (Pilihan)', bold: true),
            subtitle: txt(prefs.hasUserName ? prefs.userName : 'Belum ditetapkan', color: E555Contrast.secondaryText),
            trailing: Icon(Icons.edit_outlined, color: green),
            enabled: !busy, onTap: busy ? null : editProfile),
          txt('Tambah, tukar atau padam nama pada bila-bila masa. Rekod kewangan tidak berubah.', size: 12),
        ]),
        section('Paparan & Kebolehcapaian', [
          settingSwitch('Mod Gelap', prefs.darkMode, (v) => change(() => prefs.setDarkMode(v)), subtitle: 'Paparan gelap untuk persekitaran kurang cahaya.'),
          txt('Saiz Teks', bold: true),
          Row(children: [txt('Aa', size: 12), Expanded(child: Slider(value: draftSize ?? prefs.fontSize,
            min: 16, max: 22, divisions: 3, label: (draftSize ?? prefs.fontSize).round().toString(), activeColor: green,
            onChanged: busy ? null : (v) => setState(() => draftSize = v),
            onChangeEnd: busy ? null : (v) => change(() => prefs.setFontSize(v)),
          )), txt('Aa', size: 24)]),
          txt('Saiz: ${(draftSize ?? prefs.fontSize).round()} • Digunakan selepas slider dilepaskan.', size: 12),
          settingSwitch('Kontras Tinggi (Anti-Silau)', prefs.highContrast, (v) => change(() => prefs.setHighContrast(v)), subtitle: 'Tema anti-silau; menggantikan Mod Gelap apabila diaktifkan.'),
          settingSwitch('Teks-ke-Suara', prefs.textToSpeech, (v) => change(() => prefs.setTextToSpeech(v)), subtitle: 'Dengar ringkasan pada halaman Utama.'),
          settingSwitch('Kekal Skrin Hidup', prefs.keepAwake, (v) => change(() => prefs.setKeepAwake(v)), subtitle: 'Skrin kekal hidup ketika E-555 dibuka.'),
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: E555Contrast.resolve(const Color(0xFFF2F2F2), Colors.white, const Color(0xFF303030)), borderRadius: BorderRadius.circular(10)),
            child: Text('Contoh saiz teks', textAlign: TextAlign.center, style: TextStyle(fontSize: 16 * ((draftSize ?? prefs.fontSize) / prefs.fontSize), color: E555Contrast.text))),
        ]),
        section('Bahasa', [const ListTile(contentPadding: EdgeInsets.zero, title: Text('Melayu'), trailing: Icon(Icons.language))]),
        section('Tetapan Transaksi & Gerai', [
          txt('Kaedah Bayaran Utama', bold: true), txt('Pilihan awal untuk Rekod Manual. Boleh ditukar setiap transaksi.', size: 12), const SizedBox(height: 12),
          Row(children: ['Tunai', 'QR'].map((v) => Expanded(child: Padding(padding: const EdgeInsets.all(2), child: ElevatedButton(
            onPressed: busy ? null : () => change(() => prefs.setPayment(v)),
            style: ElevatedButton.styleFrom(backgroundColor: prefs.payment == v ? E555Contrast.greenFill : E555Contrast.resolve(const Color(0xFFDDDDDD), const Color(0xFFE0E0E0), const Color(0xFF404040)), foregroundColor: prefs.payment == v ? Colors.white : E555Contrast.text, elevation: 0, minimumSize: const Size(0, 48)), child: Text(v),
          )))).toList()),
          settingSwitch('Peringatan Tutup Kedai Harian', reminder?.enabled ?? false,
            reminder == null || reminderUnavailable ? null : toggleReminder, subtitle: reminderSubtitle),
          ListTile(contentPadding: EdgeInsets.zero,
            enabled: !busy && reminder != null && !reminderUnavailable,
            onTap: busy || reminder == null || reminderUnavailable ? null : pickReminderTime,
            title: txt('Masa Peringatan', bold: true),
            subtitle: txt(reminder == null ? '—' : timeLabel(reminder!.hour, reminder!.minute), color: E555Contrast.muted),
            trailing: Icon(Icons.access_time, color: green)),
          txt(reminder?.exactScheduled == true
            ? 'Peringatan tepat masa melalui Android, tanpa internet. Penghantaran tertakluk pada keadaan telefon.'
            : 'Peringatan biasa boleh lewat. Benarkan peringatan tepat masa untuk waktu yang dipilih.',
            size: 12, color: E555Contrast.muted),
          if (reminder != null && !reminder!.exactAllowed)
            TextButton.icon(onPressed: busy ? null : () async {
              await change(E555ClosingReminder.openExactSettings);
              if (mounted) await refreshReminder();
            }, icon: const Icon(Icons.alarm_on), label: const Text('BENARKAN PERINGATAN TEPAT MASA')),
          if (reminder?.exactAllowed == true && reminder?.enabled == true && reminder?.exactScheduled != true)
            TextButton(onPressed: busy ? null : () => toggleReminder(true), child: const Text('JADUALKAN SEMULA')),
          if (reminder?.exactAllowed == true)
            txt('Kebenaran peringatan tepat masa: dibenarkan.', size: 12, color: green),
          if (reminder != null && !reminder!.allowed)
            TextButton(onPressed: busy ? null : () => change(E555ClosingReminder.openSettings), child: const Text('TETAPAN NOTIFIKASI ANDROID')),
          TextButton.icon(onPressed: busy || reminder == null || reminderUnavailable ? null : testReminder,
            icon: const Icon(Icons.notifications_active_outlined), label: const Text('UJI NOTIFIKASI')),
          if (reminderUnavailable)
            TextButton(onPressed: busy ? null : refreshReminder, child: const Text('CUBA LAGI')),
        ]),
        section('Data & Storan', [
          settingSwitch('Simpan Draf Automatik', prefs.autoDraft, toggleAutoDraft, subtitle: 'Simpan borang manual dan draf suara selepas semakan model. Tidak masuk laporan sebelum SIMPAN.'),
          ListTile(contentPadding: EdgeInsets.zero, onTap: busy ? null : () => change(() async { await backupRecords(); }), title: txt('Sandarkan Rekod', bold: true), subtitle: txt('Eksport JSON. Mengandungi data kewangan; simpan secara peribadi.', size: 12), trailing: Icon(Icons.save_alt, color: green)),
          ListTile(contentPadding: EdgeInsets.zero, onTap: busy ? null : restoreRecords, title: txt('Pulihkan Rekod', bold: true), subtitle: txt('Ganti rekod daripada fail sandaran selepas pengesahan.', size: 12), trailing: Icon(Icons.restore, color: green)),
          ListTile(contentPadding: EdgeInsets.zero, onTap: busy ? null : deleteRecords,
            title: txt('Padam Semua Rekod', color: E555Contrast.dark ? E555Contrast.red : Colors.red.shade800, bold: true), trailing: Icon(Icons.delete_outline, color: E555Contrast.dark ? E555Contrast.red : Colors.red)),
        ]),
        ElevatedButton.icon(onPressed: busy ? null : () => GoRouter.of(context).go('/panduanPage'), icon: const Icon(Icons.help_outline), label: const Text('PANDUAN PENGGUNA'),
          style: ElevatedButton.styleFrom(backgroundColor: E555Contrast.whiteSurface, foregroundColor: E555Contrast.text, minimumSize: const Size(double.infinity, 50))),
        const SizedBox(height: 12),
      ]),
    )), IgnorePointer(ignoring: busy, child: const E555NavBar(width: double.infinity, height: 66, activeIndex: 3))]),
  );
  }
}
