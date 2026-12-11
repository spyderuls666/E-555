
// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart';
import 'package:flutter/material.dart' hide RepeatMode;
import '/data/e555_contrast.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:async';
import '/app_state.dart';
import '/data/e555_database.dart';
import '/data/e555_preferences.dart';
import 'package:go_router/go_router.dart';

class ManualTransactionScreen extends StatefulWidget {
  const ManualTransactionScreen({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<ManualTransactionScreen> createState() =>
      _ManualTransactionScreenState();
}

class _ManualTransactionScreenState
    extends State<ManualTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _itemController =
      TextEditingController();

  final TextEditingController _amountController =
      TextEditingController();

  final TextEditingController _quantityController = TextEditingController(text: '1');

  String transactionType = 'Jualan';
  String paymentMethod = E555Preferences.instance.payment;

  bool _isSaving = false;
  bool _restoring = false;
  bool _draftErrorShown = false;
  bool _leaving = false;
  Future<void> _draftQueue = Future<void>.value();
  bool get _hasDraft => _itemController.text.isNotEmpty || _amountController.text.isNotEmpty || _quantityController.text != '1';

  @override
  void initState() {
    super.initState();
    if (E555Preferences.instance.autoDraft) {
      _restoring = true;
      unawaited(_restoreManualDraft());
    }
    for (final c in [_itemController, _amountController, _quantityController]) { c.addListener(_changed); }
  }

  Future<void> _restoreManualDraft() async {
    try {
      final saved = await E555Database.instance.readDraft('manual');
      if (!mounted || saved is! Map) return;
      _itemController.text = saved['name'] as String;
      _amountController.text = saved['amount'] as String;
      _quantityController.text = saved['quantity'] as String;
      transactionType = saved['type'] == 'Modal' ? 'Modal' : 'Jualan';
      paymentMethod = saved['payment'] == 'QR' ? 'QR' : 'Tunai';
    } catch (e) { debugPrint('E-555 manual draft restore: $e'); }
    finally { if (mounted) setState(() => _restoring = false); }
  }

  void _changed() {
    if (_restoring || _isSaving || _leaving || !E555Preferences.instance.autoDraft) return;
    final snapshot = _hasDraft ? {'name': _itemController.text, 'amount': _amountController.text,
      'quantity': _quantityController.text, 'type': transactionType, 'payment': paymentMethod} : null;
    _draftQueue = _draftQueue.then((_) async {
      try { await E555Database.instance.saveDraft('manual', snapshot); }
      catch (e) {
        if (mounted && !_draftErrorShown) {
          _draftErrorShown = true;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Draf manual tidak dapat disimpan.')));
        }
      }
    });
  }

  static Color get yellow => E555Contrast.background;
  static Color get green => E555Contrast.greenFill;
  static Color get orange => E555Contrast.resolve(const Color(0xFFA16207), const Color(0xFF643900), const Color(0xFF854D0E));
  static const blue = Color(0xFF102C9B);
  static Color get grey => E555Contrast.resolve(const Color(0xFFDDDDDD), const Color(0xFFE0E0E0), const Color(0xFF404040));

  @override
  void dispose() {
    _itemController.dispose();
    _amountController.dispose();
    _quantityController.dispose();
    super.dispose();
  }
  void _stepQuantity(int delta) {
    final current = int.tryParse(_quantityController.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, 1000000000).toInt();
    _quantityController.text = next.toString();
  }

  // KEMBALI KE HOMEPAGE

  Future<void> _goHome() async {
    if (_isSaving || _restoring || _leaving) return;
    if (E555Preferences.instance.autoDraft && _hasDraft) {
      final choice = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Rekod belum disimpan'),
        content: const Text('Simpan draf untuk disambung kemudian, atau buang.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, 'stay'), child: const Text('KEMBALI')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'keep'), child: const Text('SIMPAN DRAF')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'discard'), child: const Text('BUANG'))],
      ));
      if (!mounted || choice == null || choice == 'stay') return;
      _leaving = true;
      try {
        await _draftQueue;
        if (choice == 'discard') await E555Database.instance.saveDraft('manual', null);
        else await E555Database.instance.saveDraft('manual', {'name': _itemController.text, 'amount': _amountController.text,
          'quantity': _quantityController.text, 'type': transactionType, 'payment': paymentMethod});
      } catch (e) {
        _leaving = false;
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal mengemas kini draf. Cuba lagi.')));
        return;
      }
    }
    if (mounted) GoRouter.of(context).go('/homePage');
  }

  // SIMPAN TRANSAKSI KE SQLITE

  Future<void> _saveTransaction() async {
    if (_isSaving || _restoring || _leaving) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final String itemName =
        _itemController.text.trim();

    final double amount =
        double.parse(_amountController.text.trim());

    final Map<String, dynamic> transaction = {
      'name': itemName,
      'quantity': int.parse(_quantityController.text.trim()),
      'source': 'manual',
      'amount': amount,
      'type': transactionType,
      'payment': paymentMethod,
      'date': DateTime.now().toIso8601String(),
    };

    setState(() {
      _isSaving = true;
    });

    try {
      await _draftQueue;
      await E555Database.instance.insertTransactions([transaction], clearDraft: 'manual');

    } catch (error) {
      debugPrint('SQLite save error: $error');

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Transaksi gagal disimpan. Sila cuba lagi.',
          ),
          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    debugPrint(
      'SQLite manual transaction saved successfully.',
    );

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    // SUCCESS NOTIFICATION

    FFAppState().update(() {
      FFAppState().showTransactionSuccess = true;
    });

    // KEMBALI KE HOMEPAGE

    GoRouter.of(context).go('/homePage');
  }

  // OPTION BUTTON

  Widget _optionButton({
    required String label,
    required bool selected,
    required Color selectedColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? selectedColor : grey,
          borderRadius: BorderRadius.circular(30),
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: _isSaving ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 14,
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? Colors.white
                        : E555Contrast.secondaryText,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // FIELD LABEL

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: E555Contrast.text,
        ),
      ),
    );
  }

  // INPUT STYLE

  InputDecoration _inputStyle(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle:  TextStyle(
        color: E555Contrast.muted,
        fontSize: 14,
      ),
      filled: true,
      fillColor: E555Contrast.resolve(const Color(0xFFE5E5E5), Colors.white, const Color(0xFF303030)),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: E555Contrast.fieldBorder,
      ),
      enabledBorder: (E555Contrast.enabled || E555Contrast.dark) ? OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: E555Contrast.fieldBorder) : null,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: E555Contrast.text,
          width: 1.5,
        ),
      ),
    );
  }

  // ACTION BUTTON

  Widget _actionButton({
    required String label,
    required Color background,
    required Color foreground,
    required VoidCallback? onPressed,
  }) {
    return Expanded(
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // MAIN INTERFACE

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Rebuild when high contrast changes.
    if (_restoring) return const Center(child: CircularProgressIndicator());
    return PopScope(
      canPop: false, onPopInvokedWithResult: (didPop, result) { if (!didPop) unawaited(_goHome()); },
      child: Container(
        width: widget.width ?? double.infinity,
        height: widget.height,
        color: yellow,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            20, 16, 20, 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // HEADER

              Row(
                children: [
                  IconButton(
                    onPressed: _isSaving ? null : _goHome,
                    tooltip: 'Kembali',
                    icon: Icon(
                      Icons.arrow_back,
                      size: 26,
                      color: E555Contrast.text,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Rekod Manual',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: E555Contrast.text,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // TRANSACTION FORM

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: E555Contrast.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: E555Contrast.muted,
                    width: 1,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Rekod Transaksi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: E555Contrast.text,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // JUALAN / MODAL

                      Container(
                        decoration: BoxDecoration(
                          color: grey,
                          borderRadius:
                              BorderRadius.circular(30),
                        ),
                        child: Row(
                          children: [
                            _optionButton(
                              label: 'Jualan',
                              selected:
                                  transactionType == 'Jualan',
                              selectedColor: green,
                              onTap: () {
                                setState(() {
                                  transactionType = 'Jualan';
                                });
                                _changed();
                              },
                            ),
                            _optionButton(
                              label: 'Modal',
                              selected:
                                  transactionType == 'Modal',
                              selectedColor: orange,
                              onTap: () {
                                setState(() {
                                  transactionType = 'Modal';
                                });
                                _changed();
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      // NAMA BARANG

                      _fieldLabel('Nama Barang'),

                      TextFormField(
                        controller: _itemController,
                        enabled: !_isSaving,
                        textCapitalization:
                            TextCapitalization.sentences,
                        style: TextStyle(
                          fontSize: 16,
                          color: E555Contrast.text,
                        ),
                        decoration:
                            _inputStyle('e.g. Minyak Masak'),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Sila masukkan nama barang';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      // KUANTITI — default 1, with optional step controls.
                      _fieldLabel('Kuantiti'),
                      Row(children: [
                        IconButton(
                          tooltip: 'Kurangkan kuantiti',
                          onPressed: _isSaving ? null : () => _stepQuantity(-1),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Expanded(child: TextFormField(
                          controller: _quantityController,
                          enabled: !_isSaving,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, color: E555Contrast.text),
                          decoration: _inputStyle('1'),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            final qty = int.tryParse(text);
                            if (!RegExp(r'^\d+$').hasMatch(text) || qty == null || qty < 1 || qty > 1000000000) {
                              return 'Kuantiti tidak sah';
                            }
                            return null;
                          },
                        )),
                        IconButton(
                          tooltip: 'Tambah kuantiti',
                          onPressed: _isSaving ? null : () => _stepQuantity(1),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ]),
                      const SizedBox(height: 20),

                      // JUMLAH RM — total, not unit price.
                      _fieldLabel('Jumlah Keseluruhan (RM)'),

                      TextFormField(
                        controller: _amountController,
                        enabled: !_isSaving,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: TextStyle(
                          fontSize: 16,
                          color: E555Contrast.text,
                        ),
                        decoration: _inputStyle('e.g. 19.50'),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          final amount = double.tryParse(text);

                          if (!RegExp(
                                r'^\d+(\.\d{1,2})?$',
                              ).hasMatch(text) ||
                              amount == null ||
                              !amount.isFinite ||
                              amount <= 0) {
                            return 'Masukkan jumlah yang sah';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 22),

                      // TUNAI / QR

                      Container(
                        decoration: BoxDecoration(
                          color: grey,
                          borderRadius:
                              BorderRadius.circular(30),
                        ),
                        child: Row(
                          children: [
                            _optionButton(
                              label: 'Tunai',
                              selected:
                                  paymentMethod == 'Tunai',
                              selectedColor: blue,
                              onTap: () {
                                setState(() {
                                  paymentMethod = 'Tunai';
                                });
                                _changed();
                              },
                            ),
                            _optionButton(
                              label: 'QR',
                              selected:
                                  paymentMethod == 'QR',
                              selectedColor: blue,
                              onTap: () {
                                setState(() {
                                  paymentMethod = 'QR';
                                });
                                _changed();
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                       Divider(
                        color: E555Contrast.border,
                      ),

                      const SizedBox(height: 12),

                      // BATAL / SIMPAN

                      Row(
                        children: [
                          _actionButton(
                            label: 'BATAL',
                            background: grey,
                            foreground: E555Contrast.secondaryText,
                            onPressed:
                                _isSaving ? null : _goHome,
                          ),
                          const SizedBox(width: 12),
                          _actionButton(
                            label: _isSaving
                                ? 'MENYIMPAN...'
                                : 'SIMPAN',
                            background: green,
                            foreground: Colors.white,
                            onPressed: _isSaving
                                ? null
                                : _saveTransaction,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}