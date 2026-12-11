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
import 'e555_transaction_row.dart';
import 'package:go_router/go_router.dart';
import 'dart:typed_data';
import 'dart:math' as math;
import 'package:record/record.dart';
import '/data/e555_offline_speech.dart';
import '/data/e555_voice_parser.dart';

class VoiceRecordScreen extends StatefulWidget {
  const VoiceRecordScreen({super.key, this.width, this.height});
  final double? width;
  final double? height;

  @override
  State<VoiceRecordScreen> createState() => _VoiceRecordScreenState();
}

class _VoiceRecordScreenState extends State<VoiceRecordScreen>
    with WidgetsBindingObserver {
  static Color get yellow => E555Contrast.background;
  static Color get green => E555Contrast.green;
  static Color get brown => E555Contrast.brown;
  static Color get grey => E555Contrast.mic;
  final _engine = E555OfflineSpeech();
  final _recorder = AudioRecorder();
  final List<Map<String, dynamic>> records = [];
  final _previews = <int, List<Map<String, dynamic>>>{};
  int _revision = 0;
  Future<bool> _draftQueue = Future<bool>.value(true);
  List<Map<String, dynamic>> _liveDrafts = [];
  final _parser = E555VoiceParser(vocabulary: E555OfflineSpeech.businessWords);
  String _lastLiveText = '';
  int _lastLiveUpdate = 0;
  String _fragmentNotice = '';
  final _previewTexts = <int, String>{};

  final List<double> _frame = [];
  StreamSubscription<Uint8List>? _audio;
  StreamSubscription<List<dynamic>>? _events;
  String transcript = '';
  String statusMessage = 'Tekan mikrofon apabila anda bersedia. (Offline)';
  bool sessionOpen = false, listening = false, isStarting = false;
  bool isStopping = false, isSaving = false, _disposed = false;
  bool _inForeground = true, _processing = false, _decodeFailed = false;
  bool _newTurn = true;
  int? _oddByte;
  double _level = 0;
  DateTime _lastPaint = DateTime.fromMillisecondsSinceEpoch(0);
  bool get _locked => sessionOpen || isStarting || isStopping || isSaving;
  bool get _hasWords => !_newTurn || _processing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _events = _engine.events.listen(_onSpeechEvent);
    if (E555Preferences.instance.autoDraft) {
      isStarting = true;
      unawaited(_restoreDraft());
    }
  }

  Future<void> _restoreDraft() async {
    try {
      final saved = await E555Database.instance.readDraft('voice');
      if (!mounted) return;
      if (saved is List) {
        final restored = saved.map((item) {
          final r = Map<String, dynamic>.from(item as Map);
          r['date'] = DateTime.parse(r['date'] as String);
          r.remove('_continuationCommand'); r.remove('_continuationId');
          r['_review'] = <String>{...((r['_review'] as List?)?.cast<String>() ?? []), 'Draf dipulihkan'}.toList();
          return r;
        }).toList();
        setState(() { records.addAll(restored); statusMessage = 'Draf dipulihkan. Semak setiap rekod sebelum simpan.'; });
      }
    } catch (e) { showMessage('Draf tidak dapat dipulihkan.', error: true); }
    finally { if (mounted) setState(() => isStarting = false); }
  }

  Future<bool> _persistDraft() {
    if (!E555Preferences.instance.autoDraft) return Future<bool>.value(true);
    final snapshot = records.map((r) => Map<String, dynamic>.from(r)).toList();
    _draftQueue = _draftQueue.then((_) async {
      try {
        await E555Database.instance.saveDraft('voice', snapshot.isEmpty ? null : snapshot);
        return true;
      } catch (e) { showMessage('Draf tidak dapat disimpan secara automatik.', error: true); return false; }
    });
    return _draftQueue;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached || state == AppLifecycleState.hidden) {
      _inForeground = false;
      if (sessionOpen) unawaited(_requestFinish());
    } else if (state == AppLifecycleState.resumed) { _inForeground = true; }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposed = true;
    unawaited(_audio?.cancel() ?? Future<void>.value());
    unawaited(_events?.cancel() ?? Future<void>.value());
    _engine.dispose();
    unawaited(_recorder.dispose());
    super.dispose();
  }

  void showMessage(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: error ? (E555Contrast.dark ? E555Contrast.redFill : Colors.red) : E555Contrast.greenFill));
  }

  void _onSpeechEvent(List<dynamic> event) {
    if (!mounted || _disposed || !sessionOpen) return;
    switch (event[0]) {
      case 'partial':
        final text = (event[1] as String).trim();
        if (text.isEmpty) { setState(() => _liveDrafts = []); return; }
        // Show a live draft as soon as the utterance has complete fields.
        // It is never appended to records until its endpoint/final event.
        final drafts = _parser.drafts(text);
        final readyDrafts = drafts.where((r) => _parser.validRecord(r) ||
            ((r['name'] as String).isNotEmpty && (r['type'] as String).isNotEmpty &&
             ((r['amount'] as num) > 0 || (r['_amountHint'] as num? ?? 0) > 0))).toList();
        setState(() {
          transcript = text; _newTurn = false; _liveDrafts = readyDrafts;
          if (!isStopping) statusMessage = 'Mendengar… (teks sementara)';
        });
        if (readyDrafts.isNotEmpty && _lastLiveText != text) {
          _lastLiveText = text;
          _lastLiveUpdate = DateTime.now().millisecondsSinceEpoch;
          debugPrint('E-555 V8F.2 live draft: $text');
        }
        break;
      case 'preview':
        final text = (event[1] as String).trim();
        final id = event[2] as int;
        final drafts = _parser.drafts(text);
        final received = DateTime.now().millisecondsSinceEpoch;
        final liveLead = _lastLiveUpdate == 0 ? -1 : received - _lastLiveUpdate;
        setState(() { _liveDrafts = []; _previews[id] = drafts; _previewTexts[id] = text; _processing = true; _revision++; });
        debugPrint('E-555 V8F.2 preview $id: $text; ${drafts.length} draft(s); stableAudio=${event[3]}ms; chunkAge=${event[4]}ms; liveLead=${liveLead}ms');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            final now = DateTime.now().millisecondsSinceEpoch;
            final audibleAt = event[5] as int;
            final estimated = audibleAt == 0 ? 'n/a' : '${now - audibleAt}ms';
            debugPrint('E-555 V8F.2 preview frame $id: ${now - received}ms after event; sinceAudibleEstimate=$estimated');
          }
        });
        break;
      case 'final':
        final text = (event[1] as String).trim();
        final fallback = event[2] == true;
        final id = event[3] as int;
        if (!_previews.containsKey(id)) return;
        final drafts = _parser.drafts(text);
        final previous = _previews[id] ?? [];
        final liveText = _previewTexts.remove(id) ?? '';
        final chosen = _parser.reconcileDrafts(previous, drafts, text, fallback: fallback);
        final last = records.isEmpty ? null : records.last;
        final command = last?['_continuationCommand'] as String?;
        final continuation = command != null && last?['_continuationId'] == id - 1
            ? _parser.continuationDraft(command, liveText, text, fallback: fallback)
            : null;
        if (continuation != null) {
          chosen.clear(); chosen.add(continuation);
          debugPrint('E-555 V8F.2 continuation $id: pending command completed; review required');
        }
        final tailCommand = fallback ? null : _parser.agreedContinuation(liveText, text);
        if (tailCommand != null && chosen.isNotEmpty) {
          final tail = chosen.last;
          if ((tail['name'] as String).isEmpty && (tail['amount'] as num) == 0) {
            tail['_continuationCommand'] = tailCommand;
            tail['_continuationId'] = id;
          }
        }
        final orphan = chosen.isEmpty && _parser.isOrphanFragment(text);
        if (orphan) {
          _fragmentNotice = 'Maklumat tambahan dikesan: "$text". Semak rekod melalui Edit.';
        }
        setState(() {
          _previews.remove(id);
          if (continuation != null) { records.removeLast(); }
          records.addAll(chosen); _revision++;
          if (_newTurn) transcript = text;
          _processing = _previews.isNotEmpty; _decodeFailed = _decodeFailed || fallback;
        });
        unawaited(_persistDraft().then<void>((_) {}));
        if (fallback) showMessage('Semakan akhir tidak tersedia. Semak rekod sebelum simpan.', error: true);
        debugPrint('E-555 V8F.2 final $id (${event[4]} ms): $text; draft count: ${records.length}; review=${chosen.map((r) => _parser.reviewMessage(r)).join(" | ")}');
        break;
      case 'ready':
        setState(() { _newTurn = true; _liveDrafts = []; _lastLiveText = ''; _lastLiveUpdate = 0; _processing = _previews.isNotEmpty; if (!isStopping) statusMessage = 'Sedia untuk transaksi seterusnya.'; });
        break;
      case 'error':
        _decodeFailed = true;
        debugPrint('E-555 streaming error: ${event[1]}');
        unawaited(_requestFinish(errorMessage: 'Pengecaman suara terganggu. Cuba lagi.'));
        break;
    }
  }

  Future<void> startListening() async {
    if (_locked || !_inForeground) return;
    setState(() { isStarting = true; transcript = ''; statusMessage = 'Menyediakan model suara offline…'; });
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) setState(() => statusMessage = 'Benarkan akses mikrofon untuk merekod suara.');
        return;
      }
      final vocabulary = <String>{};
      try {
        for (final item in await E555Database.instance.getTransactions()) {
          final name = (item['name'] ?? '').toString().trim();
          if (name.isNotEmpty) vocabulary.add(name);
          if (vocabulary.length >= 40) break;
        }
      } catch (_) { /* Built-in vocabulary remains available. */ }
      _parser.vocabulary.addAll(vocabulary);
      await _engine.prepare(vocabulary: vocabulary.toList());
      if (!mounted || !_inForeground || _disposed) return;
      await _engine.start();
      if (!mounted || !_inForeground || _disposed) return;
      _frame.clear(); _oddByte = null; _newTurn = true; _processing = false; _decodeFailed = false; _previews.clear(); _previewTexts.clear();
      for (final row in records) { row.remove('_continuationCommand'); row.remove('_continuationId'); }
      _liveDrafts = []; _fragmentNotice = ''; _lastLiveText = ''; _lastLiveUpdate = 0;
      final audio = await _recorder.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits, sampleRate: 16000, numChannels: 1,
        autoGain: false, noiseSuppress: true, echoCancel: true,
      ));
      if (!mounted || !_inForeground || _disposed) { await _recorder.stop(); return; }
      setState(() { sessionOpen = true; listening = true; statusMessage = 'Sedia mendengar secara offline.'; });
      _audio = audio.listen(_onAudio, onError: (Object error) {
        debugPrint('E-555 microphone error: $error');
        unawaited(_requestFinish(errorMessage: 'Mikrofon terganggu. Cuba lagi.'));
      }, onDone: () {
        if (sessionOpen && !isStopping) unawaited(_requestFinish(errorMessage: 'Rakaman terhenti. Cuba lagi.'));
      });
      debugPrint('E-555 STREAM microphone ready (local 16kHz PCM)');
    } catch (error) {
      debugPrint('E-555 streaming start error: $error');
      if (mounted) setState(() => statusMessage = 'Model suara atau mikrofon tidak tersedia. Semak pemasangan model dan cuba lagi.');
    } finally { if (mounted) setState(() => isStarting = false); }
  }

  void _sendFrame() {
    if (_frame.isEmpty) return;
    _engine.accept(Float32List.fromList(_frame)); _frame.clear();
  }
  void _onAudio(Uint8List bytes) {
    if (!mounted || _disposed || !sessionOpen || isStopping) return;
    try {
      var energy = 0.0; var count = 0;
      void sample(int low, int high) {
        var value = low | (high << 8);
        if (value >= 32768) value -= 65536;
        final x = value / 32768.0; energy += x * x; count++;
        _frame.add(x);
        if (_frame.length == 1600) _sendFrame();
      }
      var offset = 0;
      if (_oddByte != null && bytes.isNotEmpty) { sample(_oddByte!, bytes[0]); _oddByte = null; offset = 1; }
      for (; offset + 1 < bytes.length; offset += 2) { sample(bytes[offset], bytes[offset + 1]); }
      if (offset < bytes.length) _oddByte = bytes[offset];
      if (_engine.queued > 144) {
        unawaited(_requestFinish(errorMessage: 'Peranti terlalu perlahan. Semak rekod sebelum cuba lagi.')); return;
      }
      if (DateTime.now().difference(_lastPaint).inMilliseconds >= 100) {
        _lastPaint = DateTime.now();
        setState(() => _level = count == 0 ? 0 : (math.sqrt(energy / count) * 7).clamp(0.0, 1.0).toDouble());
      }
    } catch (error) {
      debugPrint('E-555 streaming audio error: $error');
      unawaited(_requestFinish(errorMessage: 'Rakaman terganggu. Cuba lagi.'));
    }
  }

  Future<void> _requestFinish({String? errorMessage}) async {
    if (!mounted || !sessionOpen || isStopping) return;
    setState(() { isStopping = true; listening = false; _level = 0; statusMessage = 'Memproses rekod terakhir…'; });
    try {
      await _recorder.stop();
      await _audio?.cancel(); _audio = null;
      if (_disposed) return;
      _sendFrame(); await _engine.finish();
      // Broadcast stream events are delivered asynchronously.
      await Future<void>.delayed(Duration.zero);
    } catch (error) {
      debugPrint('E-555 streaming stop error: $error'); _decodeFailed = true;
      // Unverified previews must not become saved financial records.
      _previews.clear(); _previewTexts.clear(); _liveDrafts = []; _revision++;
    } finally {
      if (mounted && !_disposed) setState(() {
        sessionOpen = false; isStopping = false; _processing = false; _liveDrafts = [];
        statusMessage = errorMessage ?? (_decodeFailed ? 'Semak semua rekod; ada pengecaman yang gagal.' : records.isEmpty ? 'Tiada transaksi dikesan. Tekan mikrofon untuk cuba lagi.' : 'Semak maklumat sebelum simpan.');
      });
    }
  }

  Future<void> toggleMic() async {
    if (isStarting || isSaving || isStopping) return;
    if (sessionOpen) { await _requestFinish(); } else { await startListening(); }
  }

  Future<void> editRecord(int index) async {
    if (isStarting || isStopping || isSaving) return;
    if (sessionOpen) await _requestFinish();
    if (!mounted || _locked || index >= records.length) return;
    final record = records[index];
    final formKey = GlobalKey<FormState>();
    String name = record['name'] as String;
    int nameFieldVersion = 0;
    final suggestions = ((record['_suggestions'] as List?)?.cast<String>() ?? <String>[]).where((s) => s != name).toList();
    String quantity = (record['quantity'] as int) > 0 ? record['quantity'].toString() : '';
    String amount = (record['amount'] as num) > 0 ? (record['amount'] as num).toStringAsFixed(2) : '';
    if ((record['_review'] as List?)?.contains('Nombor mungkin bercantum') == true) { quantity = ''; amount = ''; }
    String? type = ['Jualan', 'Modal'].contains(record['type']) ? record['type'] as String : null;
    String? payment = ['Tunai', 'QR'].contains(record['payment']) ? record['payment'] as String : null;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (context, setLocal) => AlertDialog(
        title: const Text('Edit Rekod'),
        content: SingleChildScrollView(child: Form(key: formKey, child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_parser.reviewMessage(record).isNotEmpty)
              Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_parser.reviewMessage(record), style: TextStyle(color: E555Contrast.red))),
            if ((record['_review'] as List?)?.contains('Nombor mungkin bercantum') == true)
              const Text('Kuantiti dan jumlah mungkin bercantum. Masukkan kedua-duanya secara berasingan, walaupun jumlah yang didengar betul.'),
            if ((record['_review'] as List?)?.contains('Sambungan ayat') == true)
              const Text('Rekod disambung daripada ayat sebelumnya. Semak semua maklumat.'),
            if (record['_liveSpoken'] != null) Text('Suara awal: ${record['_liveSpoken']}', style: const TextStyle(fontSize: 12)),
            if (record['_finalSpoken'] != null) Text('Suara akhir: ${record['_finalSpoken']}', style: const TextStyle(fontSize: 12)),
            TextFormField(key: ValueKey(nameFieldVersion), initialValue: name, decoration: const InputDecoration(labelText: 'Nama Barang'),
              onChanged: (v) => name = v, validator: (v) => (v ?? '').trim().isEmpty ? 'Masukkan nama barang' : null),
            if (suggestions.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Wrap(spacing: 5, runSpacing: 4, children: [
              for (final suggestion in suggestions) ActionChip(label: Text(suggestion), onPressed: () {
                setLocal(() { name = suggestion; nameFieldVersion++; });
              }),
            ])),
            const SizedBox(height: 12),
            if (_parser.reviewMessage(record).contains('Kuantiti') && (record['_quantityOptions'] as List?)?.isNotEmpty == true)
              Text('Kuantiti dikesan: ${(record['_quantityOptions'] as List).join(' / ')}. Sahkan nilai sebenar.', style: const TextStyle(fontSize: 12)),
            TextFormField(initialValue: quantity, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Kuantiti'), onChanged: (v) => quantity = v,
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                return n == null || n <= 0 || n > 1000000000 ? 'Kuantiti tidak sah' : null;
              }),
            const SizedBox(height: 12),
            if (_parser.reviewMessage(record).contains('Jumlah RM') && (record['_amountOptions'] as List?)?.isNotEmpty == true)
              Text('Jumlah dikesan: ${(record['_amountOptions'] as List).map((v) => 'RM ${(v as num).toStringAsFixed(2)}').join(' / ')}. Sahkan nilai sebenar.', style: const TextStyle(fontSize: 12)),
            TextFormField(initialValue: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Jumlah keseluruhan (RM)'), onChanged: (v) => amount = v,
              validator: (v) {
                final text = v?.trim() ?? '';
                final value = double.tryParse(text);
                if (value == null || !value.isFinite || value <= 0 || !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) return 'Jumlah tidak sah';
                return null;
              }),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: type, decoration: const InputDecoration(labelText: 'Jenis Transaksi'),
              items: ['Jualan', 'Modal'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setLocal(() => type = v), validator: (v) => v == null ? 'Pilih jenis transaksi' : null),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: payment, decoration: const InputDecoration(labelText: 'Kaedah Bayaran'),
              items: ['Tunai', 'QR'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setLocal(() => payment = v), validator: (v) => v == null ? 'Pilih kaedah bayaran' : null),
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop({'remove': true}),
            style: TextButton.styleFrom(foregroundColor: E555Contrast.dark ? E555Contrast.red : Colors.red), child: const Text('BUANG')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('BATAL')),
          TextButton(onPressed: () {
            if (formKey.currentState?.validate() ?? false) {
              Navigator.of(ctx).pop({'name': name.trim(), 'quantity': int.parse(quantity.trim()), 'amount': double.parse(amount.trim()),
                'type': type, 'payment': payment, 'date': record['date']});
            }
          }, child: const Text('SIMPAN')),
        ],
      )),
    );
    if (!mounted || result == null) return;
    if (result['remove'] == true) {
      await removeRecord(index);
    } else {
      setState(() => records[index] = result);
      await _persistDraft();
    }
  }

  Future<void> removeRecord(int index) async {
    if (_locked) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Buang Rekod'), content: const Text('Buang rekod yang belum disimpan ini?'),
      actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('BATAL')),
        TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('BUANG'))],
    ));
    if (mounted && confirmed == true) { setState(() => records.removeAt(index)); await _persistDraft(); }
  }

  Future<void> saveRecords() async {
    if (isStarting || isStopping || isSaving || records.isEmpty || _previews.isNotEmpty) return;
    final before = _revision;
    if (sessionOpen) await _requestFinish();
    if (!mounted || records.isEmpty || _locked) return;
    if (_revision != before) {
      showMessage('Rekod terakhir telah dikemas kini. Semak dan tekan Simpan sekali lagi.');
      return;
    }
    if (records.any((r) => !_parser.validRecord(r))) {
      showMessage('Sila lengkapkan dan semak semua rekod.', error: true);
      return;
    }
    setState(() => isSaving = true);
    try {
      await _draftQueue;
      // Store structured quantity and capture source in SQLite v2.
      await E555Database.instance.insertTransactions(records.map((r) {
        return <String, dynamic>{for (final key in ['name', 'quantity', 'amount', 'type', 'payment', 'date']) key: r[key], 'source': 'voice'};
      }).toList(), clearDraft: 'voice');
      debugPrint('E-555 Voice: ${records.length} transactions saved successfully.');
    } catch (error) {
      debugPrint('Voice SQLite error: $error');
      if (!mounted) return;
      setState(() => isSaving = false);
      showMessage('Transaksi gagal disimpan. Cuba lagi.', error: true);
      return;
    }
    if (!mounted) return;
    setState(() { records.clear(); isSaving = false; });
    FFAppState().update(() { FFAppState().showTransactionSuccess = true; });
    GoRouter.of(context).go('/homePage');
  }

  Future<void> goHome() async {
    if (isSaving || isStarting || isStopping) return;
    if (sessionOpen) await _requestFinish();
    if (!mounted) return;
    if (records.isNotEmpty) {
      final auto = E555Preferences.instance.autoDraft;
      final choice = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Rekod belum disimpan'),
        content: const Text('Draf tidak dimasukkan ke dalam laporan kewangan.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop('stay'), child: const Text('KEMBALI')),
          if (auto) TextButton(onPressed: () => Navigator.of(ctx).pop('keep'), child: const Text('SIMPAN DRAF')),
          TextButton(onPressed: () => Navigator.of(ctx).pop('discard'), child: const Text('BUANG')),
        ],
      ));
      if (!mounted || choice == null || choice == 'stay') return;
      if (choice == 'keep') { if (!await _persistDraft()) return; }
      else {
        try { await _draftQueue; await E555Database.instance.saveDraft('voice', null); }
        catch (e) { showMessage('Gagal membuang draf.', error: true); return; }
      }
    }
    if (mounted) GoRouter.of(context).go('/homePage');
  }

  Widget waveform() {
    const heights = [18.0, 30.0, 22.0, 48.0, 62.0, 42.0, 28.0, 20.0];
    return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(heights.length, (i) => AnimatedContainer(
        duration: const Duration(milliseconds: 120), width: 3,
        height: listening ? 5 + heights[i] * _level : 5,
        decoration: BoxDecoration(color: listening && _level > 0.3 ? green : grey,
          borderRadius: BorderRadius.circular(4)),
      )));
  }

  // Compact verification card, matching the Figma layout.
  Widget recordTile(int index, {Map<String, dynamic>? preview, bool live = false}) {
    final record = preview ?? records[index];
    final sale = record['type'] == 'Jualan';
    final cost = record['type'] == 'Modal';
    final color = sale ? E555Contrast.greenFill : cost ? E555Contrast.brownFill : grey;
    final name = record['name'] as String;
    final amount = record['amount'] as num;
    final payment = record['payment'] as String;
    final quantity = record['quantity'] as int;
    final badgeLabel = sale ? 'JUALAN' : cost ? 'Modal' : 'SEMAK';
    const badgeStyle = TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold);
    final badgeWidth = E555TransactionRow.measureText(context, badgeLabel, badgeStyle) + 12;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.fromLTRB(8, 0, 3, 0),
      decoration: BoxDecoration(color: E555Contrast.resolve(const Color(0xFFDCDCDC), const Color(0xFFE0E0E0), const Color(0xFF363636)), border: E555Contrast.cardBorder, borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        E555TransactionRow(
          leading: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
            child: Text(badgeLabel, style: badgeStyle, maxLines: 1, softWrap: false),
          ),
          leadingWidth: badgeWidth,
          leadingGap: 6,
          title: name.isEmpty ? '+ Tambah nama barang' : quantity > 1 ? '$name\u00a0(${quantity}x)' : name,
          titleColor: name.isEmpty ? brown : E555Contrast.text,
          subtitle: payment.isEmpty ? 'Pilih bayaran' : payment,
          amount: amount > 0 ? 'RM ${amount.toStringAsFixed(2)}' : 'RM ?',
          amountColor: E555Contrast.text,
          titleSize: 15,
          amountSize: 15,
          onEdit: preview != null || _previews.isNotEmpty || isStarting || isStopping || isSaving ? null : () => editRecord(index),
          editTooltip: 'Edit atau buang transaksi',
        ),
        if (preview != null) Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 5),
          child: Text(live ? 'Draf langsung • belum disahkan' : 'Draf sementara • sedang disemak', style: TextStyle(fontSize: 12, color: E555Contrast.secondaryText)),
        ),
        if (preview == null && !_parser.validRecord(record)) Padding(
          padding: EdgeInsets.fromLTRB(4, 0, 4, 5),
          child: Text('${_parser.reviewMessage(record)}. Tekan Edit.', style: TextStyle(fontSize: 12, color: E555Contrast.resolve(Colors.red, E555Contrast.red, E555Contrast.red))),
        ),
      ]),
    );
  }

  Widget actionButton(String label, Color bg, Color fg, VoidCallback? action) => Expanded(child: ElevatedButton(
    onPressed: action, style: ElevatedButton.styleFrom(backgroundColor: bg, foregroundColor: fg, elevation: 0,
      minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
    child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
  ));

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Rebuild when high contrast changes.
    final heading = isStopping ? 'Memproses...' : sessionOpen
        ? (_hasWords ? 'Mendengar...' : 'Sedia Mendengar')
        : records.isNotEmpty ? 'Semak Rekod' : 'Rekod Suara';
    return PopScope(canPop: false, onPopInvokedWithResult: (didPop, result) { if (!didPop) unawaited(goHome()); }, child: Container(
      width: widget.width ?? double.infinity, height: widget.height, color: yellow,
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: isSaving || isStarting || isStopping ? null : goHome,
            tooltip: 'Kembali', icon: Icon(Icons.arrow_back, size: 28, color: E555Contrast.text))),
          Text(heading, textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: E555Contrast.text)),
          const SizedBox(height: 8),
          Text(statusMessage, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: E555Contrast.secondaryText)),
          const SizedBox(height: 14),
          Row(children: [Expanded(child: waveform()), const SizedBox(width: 6),
            GestureDetector(onTap: toggleMic, child: Semantics(button: true, label: sessionOpen ? 'Hentikan rakaman' : 'Mulakan rakaman', child: Container(
              width: 106, height: 106, decoration: BoxDecoration(color: sessionOpen ? E555Contrast.greenFill : grey, shape: BoxShape.circle,
                border: Border.all(color: E555Contrast.resolve(const Color(0xFFD8C447), const Color(0xFF555555), const Color(0xFF707070)), width: 9)),
              child: isStarting || isStopping ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : Icon(sessionOpen ? Icons.stop : Icons.mic, size: 54, color: Colors.white),
            ))), const SizedBox(width: 6), Expanded(child: waveform())]),
          const SizedBox(height: 16),
          Text(transcript.isEmpty ? 'Contoh: Jual nasi lemak lima ringgit tunai.' : transcript,
            textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: E555Contrast.text, height: 1.3)),
          const SizedBox(height: 12),
          Text(sessionOpen ? 'Berhenti seketika untuk menambah rekod. Tunggu semakan sebelum simpan.' : 'Tekan mikrofon untuk mula. Semak rekod sebelum simpan.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: E555Contrast.secondaryText)),
        ])),
        if (records.isNotEmpty || _previews.isNotEmpty || _liveDrafts.isNotEmpty || _fragmentNotice.isNotEmpty) Container(width: double.infinity, padding: const EdgeInsets.all(16),
          decoration:  BoxDecoration(color: E555Contrast.surface, borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
            boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, -2))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Sahkan Rekod', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(sessionOpen ? '${records.length} rekod • ${_liveDrafts.length + _previews.values.fold<int>(0, (n, v) => n + v.length)} draf. Boleh terus bercakap.' : '${records.length} rekod. Pastikan semuanya betul.', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 16), ...List.generate(records.length, (i) => recordTile(i)),
            for (final draft in _previews.values.expand((v) => v)) recordTile(-1, preview: draft),
            for (final draft in _liveDrafts) recordTile(-1, preview: draft, live: true),
            if (_fragmentNotice.isNotEmpty) Text(_fragmentNotice, style: TextStyle(fontSize: 12, color: E555Contrast.red)),
            if (_previews.isNotEmpty) const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('Menyemak ketepatan rekod…')),
            if (records.any((r) => !_parser.validRecord(r))) const Padding(padding: EdgeInsets.only(top: 6), child: Text('Edit rekod bertanda sebelum simpan.')),
            const SizedBox(height: 16),
            Row(children: [actionButton('BATAL', E555Contrast.resolve(const Color(0xFFDCDCDC), const Color(0xFFE0E0E0), const Color(0xFF363636)), E555Contrast.text, isStarting || isStopping || isSaving ? null : goHome),
              const SizedBox(width: 18), actionButton(isSaving ? 'MENYIMPAN...' : 'SIMPAN', E555Contrast.greenFill, Colors.white, isStarting || isStopping || isSaving || _previews.isNotEmpty || _liveDrafts.isNotEmpty || records.isEmpty || records.any((r) => !_parser.validRecord(r)) ? null : saveRecords)]),
            const SizedBox(height: 20),
          ])),
      ])),
    ));
  }
}
