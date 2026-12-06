// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/app_state.dart';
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

class _ManualTransactionScreenState extends State<ManualTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _itemController = TextEditingController();

  final TextEditingController _amountController = TextEditingController();

  String transactionType = 'Jualan';
  String paymentMethod = 'Tunai';

  static const yellow = Color(0xFFFFE655);
  static const green = Color(0xFF16803A);
  static const orange = Color(0xFFA16207);
  static const blue = Color(0xFF102C9B);
  static const grey = Color(0xFFDDDDDD);

  @override
  void dispose() {
    _itemController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  // KEMBALI KE HOMEPAGE

  void _goHome() {
    GoRouter.of(context).go('/homePage');
  }

  // SIMPAN TRANSAKSI

  void _saveTransaction() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final String itemName = _itemController.text.trim();

    final double amount = double.parse(_amountController.text.trim());

    final Map<String, dynamic> transaction = {
      'name': itemName,
      'amount': amount,
      'type': transactionType,
      'payment': paymentMethod,
      'date': DateTime.now().toIso8601String(),
    };

    // =========================================
    // TEMPAT INTEGRASI DATABASE SEBENAR
    // =========================================
    //
    // Mod demo:
    // Transaction mengandungi maklumat input.
    // Data sebenar belum disimpan ke database.
    //
    // Ahli kumpulan perlu menyambungkan:
    // 1. Penyimpanan transaksi.
    // 2. Pengiraan jualan dan modal.
    // 3. Kemaskini sejarah transaksi.
    // 4. Kemaskini laporan kewangan.
    //
    // Trigger notifikasi hanya boleh dijalankan
    // selepas penyimpanan sebenar berjaya
    // apabila database sudah disambungkan.
    //
    // =========================================

    debugPrint('Demo transaction: $transaction');

    // AKTIFKAN SUCCESS NOTIFICATION

    FFAppState().update(() {
      FFAppState().showTransactionSuccess = true;
    });

    // KEMBALI KE HOMEPAGE

    _goHome();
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
            onTap: onTap,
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
                    color: selected ? Colors.white : Colors.black87,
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
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
    );
  }

  // INPUT STYLE

  InputDecoration _inputStyle(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Colors.black54,
        fontSize: 14,
      ),
      filled: true,
      fillColor: const Color(0xFFE5E5E5),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: Colors.black,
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
    required VoidCallback onPressed,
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
    return Container(
      width: widget.width ?? double.infinity,
      height: widget.height,
      color: yellow,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20,
          16,
          20,
          24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER

            Row(
              children: [
                IconButton(
                  onPressed: _goHome,
                  tooltip: 'Kembali',
                  icon: const Icon(
                    Icons.arrow_back,
                    size: 26,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Rekod Manual',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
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
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.black54,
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Rekod Transaksi',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // JUALAN / MODAL

                    Container(
                      decoration: BoxDecoration(
                        color: grey,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        children: [
                          _optionButton(
                            label: 'Jualan',
                            selected: transactionType == 'Jualan',
                            selectedColor: green,
                            onTap: () {
                              setState(() {
                                transactionType = 'Jualan';
                              });
                            },
                          ),
                          _optionButton(
                            label: 'Modal',
                            selected: transactionType == 'Modal',
                            selectedColor: orange,
                            onTap: () {
                              setState(() {
                                transactionType = 'Modal';
                              });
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
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black,
                      ),
                      decoration: _inputStyle('e.g. Minyak Masak'),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Sila masukkan nama barang';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    // JUMLAH RM

                    _fieldLabel('Jumlah (RM)'),

                    TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black,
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
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        children: [
                          _optionButton(
                            label: 'Tunai',
                            selected: paymentMethod == 'Tunai',
                            selectedColor: blue,
                            onTap: () {
                              setState(() {
                                paymentMethod = 'Tunai';
                              });
                            },
                          ),
                          _optionButton(
                            label: 'QR',
                            selected: paymentMethod == 'QR',
                            selectedColor: blue,
                            onTap: () {
                              setState(() {
                                paymentMethod = 'QR';
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Divider(
                      color: Colors.black26,
                    ),

                    const SizedBox(height: 12),

                    // BATAL / SIMPAN

                    Row(
                      children: [
                        _actionButton(
                          label: 'BATAL',
                          background: grey,
                          foreground: Colors.black87,
                          onPressed: _goHome,
                        ),
                        const SizedBox(width: 12),
                        _actionButton(
                          label: 'SIMPAN',
                          background: green,
                          foreground: Colors.white,
                          onPressed: _saveTransaction,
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
    );
  }
}
