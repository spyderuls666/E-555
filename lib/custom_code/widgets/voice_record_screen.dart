// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:async';
import '/app_state.dart';
import 'package:go_router/go_router.dart';

class VoiceRecordScreen extends StatefulWidget {
  const VoiceRecordScreen({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<VoiceRecordScreen> createState() => _VoiceRecordScreenState();
}

class _VoiceRecordScreenState extends State<VoiceRecordScreen> {
  static const yellow = Color(0xFFFFE655);
  static const green = Color(0xFF16803A);
  static const brown = Color(0xFF965C09);
  static const grey = Color(0xFF777777);

  bool listening = true;
  String transcript = '';
  int nextRecord = 0;

  Timer? demoTimer;

  final List<Map<String, dynamic>> records = [];

  // DATA CONTOH UNTUK MENGUJI UI

  final List<Map<String, dynamic>> samples = [
    {
      'speech': 'Jual nasi lemak lima ringgit cash.',
      'name': 'Nasi Lemak',
      'amount': 5.00,
      'type': 'Jualan',
      'payment': 'Tunai',
    },
    {
      'speech': 'Jual lima ringgit tunai.',
      'name': '',
      'amount': 5.00,
      'type': 'Jualan',
      'payment': 'Tunai',
    },
    {
      'speech': 'Jual Milo dua ringgit lima puluh sen QR.',
      'name': 'Milo',
      'amount': 2.50,
      'type': 'Jualan',
      'payment': 'QR',
    },
    {
      'speech': 'Beli bawang tiga ringgit '
          'empat puluh lima sen tunai.',
      'name': 'Bawang',
      'amount': 3.45,
      'type': 'Modal',
      'payment': 'Tunai',
    },
  ];

  @override
  void initState() {
    super.initState();
    startDemo();
  }

  @override
  void dispose() {
    demoTimer?.cancel();
    super.dispose();
  }

  // SIMULASI PENGECAMAN SUARA

  void startDemo() {
    demoTimer?.cancel();

    demoTimer = Timer.periodic(
      const Duration(milliseconds: 1400),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (nextRecord >= samples.length) {
          timer.cancel();
          setState(() => listening = false);
          return;
        }

        final sample = samples[nextRecord];

        setState(() {
          transcript += '${sample['speech']} ';

          records.add(
            Map<String, dynamic>.from(sample),
          );

          nextRecord++;

          if (nextRecord >= samples.length) {
            listening = false;
            timer.cancel();
          }
        });
      },
    );
  }

  // HENTIKAN RAKAMAN

  void stopListening() {
    demoTimer?.cancel();

    setState(() {
      listening = false;
    });
  }

  // MICROPHONE CONTROL

  void toggleMic() {
    if (listening) {
      stopListening();
    } else if (nextRecord < samples.length) {
      setState(() {
        listening = true;
      });

      startDemo();
    }
  }

  // KEMBALI KE HOMEPAGE

  void goHome() {
    demoTimer?.cancel();

    GoRouter.of(context).go('/homePage');
  }

  // EDIT TRANSAKSI

  Future<void> editRecord(int index) async {
    if (listening) {
      stopListening();
    }

    final record = records[index];
    final formKey = GlobalKey<FormState>();

    String name = record['name'] as String;

    String amount = (record['amount'] as double).toStringAsFixed(2);

    String type = record['type'] as String;

    String payment = record['payment'] as String;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setLocal) {
          return AlertDialog(
            title: const Text('Edit Rekod'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // NAMA BARANG

                    TextFormField(
                      initialValue: name,
                      decoration: const InputDecoration(
                        labelText: 'Nama Barang',
                      ),
                      onChanged: (v) => name = v,
                      validator: (v) {
                        if ((v ?? '').trim().isEmpty) {
                          return 'Masukkan nama barang';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 12),

                    // JUMLAH

                    TextFormField(
                      initialValue: amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Jumlah (RM)',
                      ),
                      onChanged: (v) => amount = v,
                      validator: (v) {
                        final s = v?.trim() ?? '';
                        final n = double.tryParse(s);

                        if (n == null ||
                            !n.isFinite ||
                            n <= 0 ||
                            !RegExp(
                              r'^\d+(\.\d{1,2})?$',
                            ).hasMatch(s)) {
                          return 'Jumlah tidak sah';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 12),

                    // JENIS TRANSAKSI

                    DropdownButtonFormField<String>(
                      value: type,
                      decoration: const InputDecoration(
                        labelText: 'Jenis Transaksi',
                      ),
                      items: ['Jualan', 'Modal']
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(v),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setLocal(() {
                            type = v;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 12),

                    // KAEDAH BAYARAN

                    DropdownButtonFormField<String>(
                      value: payment,
                      decoration: const InputDecoration(
                        labelText: 'Kaedah Bayaran',
                      ),
                      items: ['Tunai', 'QR']
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(v),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setLocal(() {
                            payment = v;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                },
                child: const Text('BATAL'),
              ),
              TextButton(
                onPressed: () {
                  if (formKey.currentState?.validate() ?? false) {
                    Navigator.of(ctx).pop({
                      'name': name.trim(),
                      'amount': double.parse(amount.trim()),
                      'type': type,
                      'payment': payment,
                    });
                  }
                },
                child: const Text('SIMPAN'),
              ),
            ],
          );
        },
      ),
    );

    if (mounted && result != null) {
      setState(() {
        records[index] = result;
      });
    }
  }

  // SIMPAN TRANSAKSI

  void saveRecords() {
    if (records.isEmpty) {
      return;
    }

    if (listening) {
      stopListening();
    }

    // PASTIKAN SEMUA NAMA BARANG LENGKAP

    final missingName = records.any(
      (r) => (r['name'] as String).trim().isEmpty,
    );

    if (missingName) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sila lengkapkan nama barang.',
          ),
          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    // PASTIKAN JUMLAH TRANSAKSI SAH

    final invalidAmount = records.any(
      (r) {
        final amount = r['amount'];

        return amount is! num || !amount.isFinite || amount <= 0;
      },
    );

    if (invalidAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sila masukkan jumlah yang sah.',
          ),
          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    // =====================================
    // TEMPAT INTEGRASI DATABASE SEBENAR
    // =====================================
    //
    // Mod demo:
    // Data belum disimpan ke database.
    //
    // Ahli kumpulan perlu menyambungkan:
    // 1. Penyimpanan transaksi.
    // 2. Pengiraan jualan dan modal.
    // 3. Kemaskini sejarah dan laporan.
    //
    // Trigger di bawah hanya boleh dijalankan
    // selepas penyimpanan sebenar berjaya
    // apabila database sudah disambungkan.
    //
    // =====================================

    FFAppState().update(() {
      FFAppState().showTransactionSuccess = true;
    });

    // KEMBALI KE HOMEPAGE

    goHome();
  }

  // GELOMBANG SUARA

  Widget waveform() {
    final heights = [
      18.0,
      30.0,
      22.0,
      48.0,
      62.0,
      42.0,
      28.0,
      20.0,
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(
        heights.length,
        (i) => Container(
          width: 3,
          height: listening ? heights[i] : 8,
          decoration: BoxDecoration(
            color: grey,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }

  // KAD TRANSAKSI

  Widget recordTile(int index) {
    final record = records[index];

    final bool sale = record['type'] == 'Jualan';

    final color = sale ? green : brown;
    final name = record['name'] as String;
    final amount = record['amount'] as double;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFDCDCDC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // LABEL JUALAN ATAU MODAL

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 7,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              sale ? 'JUALAN' : 'MODAL',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(width: 8),

          // NAMA BARANG DAN BAYARAN

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name.isEmpty)
                  InkWell(
                    onTap: () {
                      editRecord(index);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFB547),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '+ Add item name',
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  )
                else
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                Text(
                  record['payment'] as String,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 4),

          // JUMLAH TRANSAKSI

          Text(
            'RM ${amount.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),

          // EDIT BUTTON

          IconButton(
            onPressed: () {
              editRecord(index);
            },
            tooltip: 'Edit transaksi',
            icon: const Icon(
              Icons.edit_outlined,
              size: 19,
              color: Colors.black,
            ),
          ),
        ],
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // BAHAGIAN ATAS

            Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                16,
                20,
                24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // BACK BUTTON

                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: goHome,
                      tooltip: 'Kembali',
                      icon: const Icon(
                        Icons.arrow_back,
                        size: 28,
                        color: Colors.black,
                      ),
                    ),
                  ),

                  // STATUS RAKAMAN

                  Text(
                    listening ? 'Mendengar...' : 'Semak Rekod',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Mod demo suara',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // MICROPHONE DAN WAVEFORM

                  Row(
                    children: [
                      Expanded(
                        child: waveform(),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: toggleMic,
                        child: Semantics(
                          button: true,
                          label: listening ? 'Hentikan demo' : 'Sambung demo',
                          child: Container(
                            width: 130,
                            height: 130,
                            decoration: BoxDecoration(
                              color: grey,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(
                                  0xFFD8C447,
                                ),
                                width: 9,
                              ),
                            ),
                            child: const Icon(
                              Icons.mic,
                              size: 68,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: waveform(),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // AUTO TRANSCRIPT

                  Text(
                    transcript.isEmpty
                        ? 'Menunggu input suara...'
                        : transcript.trim(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                      color: Colors.black,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),

            // AUTO PAPAR SAHKAN REKOD

            if (records.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 6,
                      offset: Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Sahkan Rekod',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // SENARAI TRANSAKSI

                    ...List.generate(
                      records.length,
                      recordTile,
                    ),

                    const SizedBox(height: 16),

                    // BUTANG BATAL DAN SIMPAN

                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: goHome,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDCDCDC),
                              foregroundColor: Colors.black,
                              elevation: 0,
                              minimumSize: const Size(0, 48),
                              side: const BorderSide(
                                color: Colors.black,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  30,
                                ),
                              ),
                            ),
                            child: const Text(
                              'BATAL',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: saveRecords,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: green,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  30,
                                ),
                              ),
                            ),
                            child: const Text(
                              'SIMPAN',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
