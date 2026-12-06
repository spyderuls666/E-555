// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

class ReportScreen extends StatefulWidget {
  const ReportScreen({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const yellow = Color(0xFFFFE655);
  static const green = Color(0xFF16803A);
  static const brown = Color(0xFF965C09);

  String period = 'Harian';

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

  String money(double amount) {
    return 'RM ${amount.toStringAsFixed(2)}';
  }

  double total(Iterable<Map<String, dynamic>> list) {
    return list.fold<double>(
      0,
      (sum, record) => sum + (record['amount'] as double),
    );
  }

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

  Widget card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black26),
      ),
      child: child,
    );
  }

  Widget periodSelector() {
    return Row(
      children: ['Harian', 'Mingguan', 'Bulanan'].map((value) {
        final selected = period == value;

        return Expanded(
          child: Semantics(
            selected: selected,
            button: true,
            child: Material(
              color: selected ? green : Colors.white,
              child: InkWell(
                onTap: () => setState(() => period = value),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 2,
                  ),
                  child: Text(
                    value,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget paymentBar(
    String title,
    double value,
    double all,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: txt(title, bold: true)),
            txt(money(value), size: 14),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: all == 0 ? 0 : (value / all).clamp(0.0, 1.0).toDouble(),
            minHeight: 12,
            color: green,
            backgroundColor: Colors.black12,
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget transactionGroup(
    String title,
    Iterable<Map<String, dynamic>> list,
    Color color,
  ) {
    return card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          txt(title, bold: true, color: color),
          const Divider(),
          if (list.isEmpty) txt('Tiada rekod', size: 14),
          ...list.map(
            (record) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: txt(
                      record['name'] as String,
                      size: 14,
                    ),
                  ),
                  txt(
                    money(record['amount'] as double),
                    size: 14,
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
          Row(
            children: [
              Expanded(child: txt('Jumlah', bold: true)),
              txt(
                money(total(list)),
                bold: true,
                color: color,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void pdfNotice() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Laporan PDF'),
        content: const Text(
          'Penjanaan fail PDF belum disambungkan.',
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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final start = period == 'Harian'
        ? today
        : period == 'Mingguan'
            ? today.subtract(
                Duration(days: now.weekday - 1),
              )
            : DateTime(now.year, now.month);

    final visible = records.where(
      (r) => !(r['date'] as DateTime).isBefore(start),
    );

    final sales = visible.where(
      (r) => r['type'] == 'Jualan',
    );

    final costs = visible.where(
      (r) => r['type'] == 'Modal',
    );

    final income = total(sales);
    final modal = total(costs);
    final profit = income - modal;

    final cash = total(
      sales.where((r) => r['payment'] == 'Tunai'),
    );

    final qr = total(
      sales.where((r) => r['payment'] == 'QR'),
    );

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
                  txt('Laporan', size: 26, bold: true),
                  const SizedBox(height: 14),
                  periodSelector(),
                  const SizedBox(height: 10),
                  txt('Data contoh', size: 13),
                  const SizedBox(height: 10),
                  card(
                    Column(
                      children: [
                        txt('Untung Bersih', bold: true),
                        const SizedBox(height: 10),
                        txt(
                          money(profit),
                          size: 32,
                          bold: true,
                          color: profit < 0 ? brown : Colors.black,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: card(
                          Column(
                            children: [
                              txt(
                                'Jumlah Modal',
                                size: 14,
                                bold: true,
                              ),
                              const SizedBox(height: 6),
                              txt(
                                '-${money(modal)}',
                                color: brown,
                                bold: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: card(
                          Column(
                            children: [
                              txt(
                                'Jumlah Jualan',
                                size: 14,
                                bold: true,
                              ),
                              const SizedBox(height: 6),
                              txt(
                                '+${money(income)}',
                                color: green,
                                bold: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        txt(
                          'Pecahan Bayaran Jualan',
                          bold: true,
                        ),
                        const SizedBox(height: 16),
                        paymentBar('Tunai', cash, income),
                        paymentBar('QR', qr, income),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  txt(
                    'Ringkasan Jualan & Modal',
                    size: 18,
                    bold: true,
                  ),
                  const SizedBox(height: 10),
                  transactionGroup(
                    'Barang Dijual / Jualan',
                    sales,
                    green,
                  ),
                  const SizedBox(height: 10),
                  transactionGroup(
                    'Stok Masuk / Modal',
                    costs,
                    brown,
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: pdfNotice,
                    icon: const Icon(
                      Icons.picture_as_pdf_outlined,
                    ),
                    label: const Text(
                      'MUAT TURUN PDF',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(double.infinity, 52),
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
            activeIndex: 1,
          ),
        ],
      ),
    );
  }
}

// Set your widget name, define your parameter, and then add the
// boilerplate code using the `</>` button on the right!
