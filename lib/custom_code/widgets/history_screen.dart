// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart';
import 'package:flutter/material.dart' hide RepeatMode;
import '/data/e555_contrast.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!
import '/app_state.dart';
import '/data/e555_database.dart';
import '/data/e555_item_label.dart';
import 'e555_transaction_row.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.width, this.height});
  final double? width;
  final double? height;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static Color get yellow => E555Contrast.background;
  static Color get green => E555Contrast.green;
  static Color get red => E555Contrast.red;
  List<Map<String,dynamic>> records = [];
  String query = '', filter = 'Semua';
  bool loading = true, failed = false, editing = false;
  int version = 0;
  @override
  void initState() { super.initState(); FFAppState().addListener(load); load(); }
  @override
  void dispose() { FFAppState().removeListener(load); super.dispose(); }
  Future<void> load() async {
    if (!mounted) return;
    final token = ++version;
    setState(() { loading = true; failed = false; });
    try {
      final result = await E555Database.instance.getTransactions();
      if (!mounted || token != version) return;
      setState(() { records = result; loading = false; });
    } catch (e) {
      debugPrint('History load error: $e');
      if (!mounted || token != version) return;
      setState(() { loading = false; failed = true; });
    }
  }
  String dateGroup(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final day = DateTime(d.year,d.month,d.day);
    if (day == today) return 'Hari Ini';
    if (day == yesterday) return 'Semalam';
    return '${d.day}/${d.month}/${d.year}';
  }
  String timeLabel(DateTime d) => '${d.hour % 12 == 0 ? 12 : d.hour % 12}:${d.minute.toString().padLeft(2,'0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  Future<void> edit(Map<String,dynamic> r) async {
    if (editing) return;
    setState(() => editing = true);
    final item = E555ItemLabel.fromRecord(r);
    final form = GlobalKey<FormState>();
    String name = item.name, qty = item.quantity.toString(), amount = (r['amount'] as num).toStringAsFixed(2);
    String type = r['type'] as String, payment = r['payment'] as String;
    try {
      final ok = await showDialog<String>(context: context, builder: (ctx) => StatefulBuilder(builder: (context, local) => AlertDialog(
        title: const Text('Edit Transaksi'),
        content: SingleChildScrollView(child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(initialValue: name, decoration: const InputDecoration(labelText: 'Nama Barang'), onChanged: (v) => name = v, validator: (v) => (v ?? '').trim().isEmpty ? 'Nama diperlukan' : null),
          TextFormField(initialValue: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kuantiti'), onChanged: (v) => qty = v, validator: (v) { final n = int.tryParse((v ?? '').trim()); return n == null || n < 1 || n > 1000000000 ? 'Kuantiti tidak sah' : null; }),
          TextFormField(initialValue: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Jumlah keseluruhan (RM)'), onChanged: (v) => amount = v, validator: (v) { final s = (v ?? '').trim(); final n = double.tryParse(s); return n == null || !n.isFinite || n <= 0 || !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(s) ? 'Jumlah tidak sah' : null; }),
          DropdownButtonFormField<String>(initialValue: type, decoration: const InputDecoration(labelText: 'Jenis Transaksi'), items: ['Jualan','Modal'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) { if (v != null) local(() => type = v); }),
          DropdownButtonFormField<String>(initialValue: payment, decoration: const InputDecoration(labelText: 'Kaedah Bayaran'), items: ['Tunai','QR'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) { if (v != null) local(() => payment = v); }),
        ]))), actions: [TextButton(onPressed: () => Navigator.of(ctx).pop('delete'), style: TextButton.styleFrom(foregroundColor: red), child: const Text('PADAM')), TextButton(onPressed: () => Navigator.of(ctx).pop('cancel'), child: const Text('BATAL')), TextButton(onPressed: () { if (form.currentState?.validate() ?? false) Navigator.of(ctx).pop('save'); }, child: const Text('SIMPAN'))],
      )));
      if (!mounted) return;
      if (ok == 'delete') {
        final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
          title: const Text('Padam Transaksi?'),
          content: Text('Padam ${item.historyLabel}? Jumlah kewangan akan dikemas kini. Tindakan ini tidak boleh dibatalkan.'),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('BATAL')),
            TextButton(onPressed: () => Navigator.of(ctx).pop(true), style: TextButton.styleFrom(foregroundColor: red), child: const Text('PADAM')),
          ],
        ));
        if (!mounted || confirm != true) return;
        final count = await E555Database.instance.deleteTransaction(r['id'] as int);
        if (count != 1) throw StateError('Transaksi tidak ditemui.');
        FFAppState().update(() {});
        if (mounted) ScaffoldMessenger.of(context).showSnackBar( SnackBar(content: Text('Transaksi dipadam.'), backgroundColor: E555Contrast.greenFill));
        return;
      }
      if (ok != 'save') return;
      final count = await E555Database.instance.updateTransaction(r['id'] as int, {'name': name.trim(), 'quantity': int.parse(qty.trim()), 'amount': double.parse(amount.trim()), 'type': type, 'payment': payment, 'date': r['date']});
      if (count != 1) throw StateError('Transaksi tidak ditemui.');
      FFAppState().update(() {});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar( SnackBar(content: Text('Transaksi berjaya dikemas kini.'), backgroundColor: E555Contrast.greenFill));
    } catch (e) {
      debugPrint('History update error: $e');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar( SnackBar(content: Text('Gagal mengubah transaksi.'), backgroundColor: E555Contrast.redFill));
    } finally { if (mounted) setState(() => editing = false); }
  }
  Widget tile(Map<String, dynamic> r) {
    final date = (r['date'] as DateTime).toLocal();
    final sale = r['type'] == 'Jualan';
    final color = sale ? green : red;
    final item = E555ItemLabel.fromRecord(r);
    return Column(
      key: ValueKey(r['id']),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        E555TransactionRow(
          leading: Tooltip(
            message: r['source'] == 'voice' ? 'Rekod Suara' : r['source'] == 'manual' ? 'Rekod Manual' : 'Sumber tidak diketahui',
            child: Icon(
              r['source'] == 'voice' ? Icons.mic : r['source'] == 'manual' ? Icons.edit_note : Icons.receipt_long_outlined,
              color: E555Contrast.secondaryText,
              size: 15,
            ),
          ),
          leadingWidth: 16,
          title: '${item.name}\u00a0(${item.quantity}x)',
          subtitle: '${timeLabel(date)} • ${r['payment']}',
          amount: '${sale ? '+' : '-'}${e555Money(e555Cents(r)).replaceFirst('RM ', 'RM')}',
          amountColor: color,
          onEdit: editing ? null : () => edit(r),
          editTooltip: 'Edit transaksi ${item.name}',
        ),
         Divider(
          height: 1,
          thickness: 1,
          color: E555Contrast.mic,
          endIndent: 48,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Rebuild when high contrast changes.
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final record in records) {
      if (filter != 'Semua' && record['type'] != filter) continue;
      final searchable = '${E555ItemLabel.fromRecord(record).historyLabel} ${record['type']} ${record['payment']}';
      if (!searchable.toLowerCase().contains(query.trim().toLowerCase())) continue;
      final date = (record['date'] as DateTime).toLocal();
      groups.putIfAbsent(dateGroup(date), () => []).add(record);
    }
    return Container(
      width: widget.width ?? double.infinity,
      height: widget.height ?? double.infinity,
      color: yellow,
      child: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: load,
              color: green,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 24, 14, 16),
                children: [
                  TextField(
                    onChanged: (v) => setState(() => query = v),
                    style: TextStyle(color: E555Contrast.text, fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Cari Transaksi',
                      hintStyle:  TextStyle(color: E555Contrast.muted),
                      filled: true,
                      fillColor: E555Contrast.resolve(const Color(0xFFF2EDF4), Colors.white, const Color(0xFF303030)),
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(32),
                        borderSide: E555Contrast.fieldBorder,
                      ),
                      enabledBorder: (E555Contrast.enabled || E555Contrast.dark) ? OutlineInputBorder(borderRadius: BorderRadius.circular(32), borderSide: E555Contrast.fieldBorder) : null,
                      prefixIcon: PopupMenuButton<String>(
                        tooltip: 'Tapis transaksi',
                        icon: Icon(Icons.menu, color: E555Contrast.secondaryText),
                        initialValue: filter,
                        onSelected: (v) => setState(() => filter = v),
                        itemBuilder: (_) => ['Semua', 'Jualan', 'Modal']
                            .map((v) => PopupMenuItem(value: v, child: Text(v)))
                            .toList(),
                      ),
                      suffixIcon: Icon(Icons.search, color: E555Contrast.secondaryText),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (filter != 'Semua') ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 6),
                      child: Text('Tapis: $filter'),
                    ),
                  ],
                  if (loading)
                     Center(child: CircularProgressIndicator(color: green))
                  else if (failed)
                    Column(children: [
                      const Text('Gagal memuatkan transaksi.'),
                      TextButton(onPressed: load, child: const Text('CUBA LAGI')),
                    ])
                  else
                    Container(
                      padding: const EdgeInsets.fromLTRB(9, 13, 9, 15),
                      decoration: BoxDecoration(
                        color: E555Contrast.surface,
                        border: E555Contrast.cardBorder,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (groups.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('Tiada transaksi ditemui.', textAlign: TextAlign.center),
                            ),
                          for (final entry in groups.entries) ...[
                            if (entry.key != groups.keys.first) const SizedBox(height: 26),
                            Padding(
                              padding: const EdgeInsets.only(left: 2, bottom: 3),
                              child: Semantics(
                                header: true,
                                child: Text(entry.key, style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold, color: E555Contrast.text,
                                )),
                              ),
                            ),
                            ...entry.value.map(tile),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const E555NavBar(width: double.infinity, height: 66, activeIndex: 2),
        ],
      ),
    );
  }
}
