// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const yellow = Color(0xFFFFE655);
  static const green = Color(0xFF16803A);
  static const red = Color(0xFFB91C1C);

  String query = '';

  late final List<Map<String, dynamic>> records;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    records = [
      {
        'name': 'Nasi Lemak (2x)',
        'amount': 10.0,
        'type': 'Jualan',
        'payment': 'Tunai',
        'date': now,
      },
      {
        'name': 'Jualan Pantai',
        'amount': 5.0,
        'type': 'Jualan',
        'payment': 'QR',
        'date': now,
      },
      {
        'name': 'Milo',
        'amount': 2.50,
        'type': 'Jualan',
        'payment': 'Tunai',
        'date': now,
      },
      {
        'name': 'Bawang',
        'amount': 3.45,
        'type': 'Modal',
        'payment': 'Tunai',
        'date': now,
      },
      {
        'name': 'Nasi Ayam',
        'amount': 5.0,
        'type': 'Jualan',
        'payment': 'QR',
        'date': yesterday,
      },
      {
        'name': 'Ais Sepaket',
        'amount': 2.50,
        'type': 'Modal',
        'payment': 'Tunai',
        'date': yesterday,
      },
    ];
  }

  bool sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String dateLabel(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> editRecord(
    Map<String, dynamic> record,
  ) async {
    final formKey = GlobalKey<FormState>();

    String name = record['name'] as String;
    String amount = (record['amount'] as double).toStringAsFixed(2);
    String type = record['type'] as String;
    String payment = record['payment'] as String;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setLocal) {
          return AlertDialog(
            title: const Text('Edit Transaksi'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      initialValue: name,
                      onChanged: (v) => name = v,
                      decoration: const InputDecoration(
                        labelText: 'Nama Barang',
                      ),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Nama diperlukan' : null,
                    ),
                    TextFormField(
                      initialValue: amount,
                      onChanged: (v) => amount = v,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Jumlah (RM)',
                      ),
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
                          setLocal(() => type = v);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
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
                          setLocal(() => payment = v);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('BATAL'),
              ),
              TextButton(
                onPressed: () {
                  if (formKey.currentState?.validate() ?? false) {
                    Navigator.of(ctx).pop(true);
                  }
                },
                child: const Text('SIMPAN'),
              ),
            ],
          );
        },
      ),
    );

    if (mounted && saved == true) {
      setState(() {
        record['name'] = name.trim();
        record['amount'] = double.parse(amount.trim());
        record['type'] = type;
        record['payment'] = payment;
      });
    }
  }

  Widget recordTile(Map<String, dynamic> record) {
    final sale = record['type'] == 'Jualan';
    final color = sale ? green : red;
    final amount = record['amount'] as double;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.black12),
        ),
      ),
      child: Row(
        children: [
          Icon(
            sale ? Icons.arrow_downward : Icons.arrow_upward,
            color: color,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record['name'] as String,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${record['type']} • ${record['payment']}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  dateLabel(record['date'] as DateTime),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${sale ? '+' : '-'}RM '
            '${amount.toStringAsFixed(2)}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          IconButton(
            onPressed: () => editRecord(record),
            tooltip: 'Edit transaksi',
            icon: const Icon(
              Icons.edit_outlined,
              color: Colors.black54,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget section(
    String title,
    List<Map<String, dynamic>> list,
  ) {
    if (list.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          ...list.map(recordTile),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final visible = records.where((record) {
      final text = '${record['name']} ${record['type']} '
          '${record['payment']}';

      return text.toLowerCase().contains(
            query.toLowerCase().trim(),
          );
    }).toList();

    final today = visible
        .where(
          (r) => sameDay(r['date'] as DateTime, now),
        )
        .toList();

    final older = visible
        .where(
          (r) => !sameDay(r['date'] as DateTime, now),
        )
        .toList();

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
                  const Text(
                    'Sejarah',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: (v) => setState(() => query = v),
                    style: const TextStyle(
                      color: Colors.black,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Cari Transaksi',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.black54,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Data contoh • Perubahan sementara',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (visible.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Tiada transaksi ditemui.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  section('Hari Ini', today),
                  section('Semalam / Terdahulu', older),
                ],
              ),
            ),
          ),
          const E555NavBar(
            width: double.infinity,
            height: 66,
            activeIndex: 2,
          ),
        ],
      ),
    );
  }
}

// Set your widget name, define your parameter, and then add the
// boilerplate code using the `</>` button on the right!
