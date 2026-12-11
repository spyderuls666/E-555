import 'package:flutter/material.dart';
import '../../data/e555_preferences.dart';
import '../../data/e555_contrast.dart';

/// Optional local profile editor, opened only from Settings.
class E555ProfileForm extends StatefulWidget {
  const E555ProfileForm({super.key, required this.onSaved, this.onCancel});
  final VoidCallback onSaved;
  final VoidCallback? onCancel;

  @override
  State<E555ProfileForm> createState() => _E555ProfileFormState();
}

class _E555ProfileFormState extends State<E555ProfileForm> {
  final prefs = E555Preferences.instance;
  final form = GlobalKey<FormState>();
  late final TextEditingController name;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: prefs.userName);
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save({bool clear = false}) async {
    if (saving || (!clear && !(form.currentState?.validate() ?? false))) return;
    setState(() { saving = true; error = null; });
    try {
      if (clear) {
        await prefs.clearUserName();
      } else {
        await prefs.setUserName(name.text);
      }
    } catch (_) {
      if (mounted) setState(() { saving = false; error = 'Nama tidak dapat disimpan. Sila cuba lagi.'; });
      return;
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return Form(key: form, child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Nama Panggilan (Pilihan)',
          textAlign: TextAlign.start,
          style: TextStyle(color: E555Contrast.text, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Text('Nama ini digunakan pada halaman Utama, Tetapan dan laporan PDF yang menyokong aksaranya.',
          style: TextStyle(color: E555Contrast.text, fontSize: 16)),
        const SizedBox(height: 14),
        TextFormField(
          key: const ValueKey('e555_profile_name_input'),
          controller: name, enabled: !saving,
          maxLength: E555Preferences.maxNameLength,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          style: TextStyle(color: E555Contrast.text),
          decoration: const InputDecoration(labelText: 'Nama Panggilan', hintText: 'Contoh: Hamirul', border: OutlineInputBorder()),
          validator: (value) => E555Preferences.validateName(value ?? ''),
          onFieldSubmitted: (_) { save(); },
        ),
        Text('Nama disimpan pada peranti ini sahaja. Kosongkan nama dan tekan SIMPAN untuk membuangnya. Rekod kewangan tidak berubah.',
          style: TextStyle(color: E555Contrast.secondaryText, fontSize: 13)),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: TextStyle(color: E555Contrast.red))),
        const SizedBox(height: 16),
        ElevatedButton(
          key: const ValueKey('e555_profile_save'),
          onPressed: saving ? null : () { save(); },
          style: ElevatedButton.styleFrom(backgroundColor: E555Contrast.greenFill, foregroundColor: Colors.white,
            minimumSize: const Size(0, 48)),
          child: Text(saving ? 'MENYIMPAN...' : 'SIMPAN'),
        ),
        if (prefs.hasUserName)
          TextButton(key: const ValueKey('e555_profile_clear'), onPressed: saving ? null : () { save(clear: true); },
            child: Text('PADAM NAMA', style: TextStyle(color: E555Contrast.red))),
        TextButton(onPressed: saving ? null : widget.onCancel,
          child: Text('BATAL', style: TextStyle(color: E555Contrast.text))),
      ],
    ));
  }
}
