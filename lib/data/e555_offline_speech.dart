import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'e555_audio_frontend.dart';
import 'e555_voice_parser.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

// "OnlineRecognizer" is the Sherpa API name for incremental local decoding.
// Both recognizers run inside the device, without a network service.
class E555OfflineSpeech {
  static const names = [
    'live-encoder.int8.onnx', 'live-decoder.int8.onnx',
    'live-joiner.int8.onnx', 'live-tokens.txt',
    'final-encoder.int8.onnx', 'final-decoder.int8.onnx',
    'final-joiner.int8.onnx', 'final-tokens.txt',
  ];
  static const businessWords = <String>[
    'QR', 'QR code', 'QR Pay', 'DuitNow', 'tunai', 'cash', 'Matcha Latte',
    'Spanish Latte', 'Iced Latte', 'Americano', 'Cappuccino', 'Milk Tea',
    'Nasi Lemak', 'Ayam Gepuk', 'Chicken Burger', 'French Fries', 'Chicken Chop',
    'Takoyaki', 'Waffle', 'Milo Ais', 'Cooking Oil', 'Burger Ayam', 'Burger Daging',
    'Minyak Paket', 'Minyak Masak', 'Teh Ais', 'Ayam Goreng', 'Nasi Ayam',
    'Iced Coffee', 'Chocolate', 'Brown Sugar', 'Green Tea', 'Caramel Latte',
    'Chocolate Milkshake', 'Tepung Gandum', 'Milkshake',
  ];
  final _events = StreamController<List<dynamic>>.broadcast(sync: true);
  Stream<List<dynamic>> get events => _events.stream;
  ReceivePort? _port;
  StreamSubscription<dynamic>? _subscription;
  SendPort? _worker;
  Isolate? _isolate;
  bool _closed = false;
  int queued = 0;
  int _nextId = 0;
  final _requests = <int, Completer<void>>{};

  Future<void> prepare({List<String> vocabulary = const []}) async {
    if (_closed) throw StateError('Speech engine closed');
    if (_worker != null) return;
    final root = await getApplicationSupportDirectory();
    final folder = Directory('${root.path}/e555_ms_zipformer_v1');
    await folder.create(recursive: true);
    final paths = <String>[];
    for (final name in names) {
      final f = File('${folder.path}/$name');
      final asset = await rootBundle.load('assets/offline_voice_ms/$name');
      if (!await f.exists() || await f.length() != asset.lengthInBytes) {
        final temp = File('${f.path}.part');
        await temp.writeAsBytes(asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes), flush: true);
        await temp.rename(f.path);
      }
      paths.add(f.path);
      if (_closed) throw StateError('Speech engine closed');
    }
    // Tokenize only against the installed token tables. No network calls.
    final liveHot = await _writeHotwords(paths[3], '${folder.path}/live-hotwords.txt', vocabulary);
    final finalHot = await _writeHotwords(paths[7], '${folder.path}/final-hotwords.txt', vocabulary);
    paths.addAll([liveHot, finalHot]);
    print('E-555 V8F hotwords: live=${liveHot.isNotEmpty}, final=${finalHot.isNotEmpty}');
    final port = ReceivePort();
    _port = port;
    final ready = Completer<void>();
    _subscription = port.listen((message) {
      if (_closed) return;
      if (message is SendPort) {
        _worker = message;
        if (!ready.isCompleted) ready.complete();
        return;
      }
      final m = message as List<dynamic>;
      switch (m[0]) {
        case 'initError':
          if (!ready.isCompleted) ready.completeError(StateError('${m[1]}'));
          break;
        case 'ack':
          if (queued > 0) queued--;
          break;
        case 'reply':
          final request = _requests.remove(m[1]);
          if (request != null && !request.isCompleted) {
            if (m[2] == true) { request.complete(); }
            else { request.completeError(StateError('${m[3]}')); }
          }
          break;
        default:
          if (!_events.isClosed) _events.add(m);
      }
    });
    try {
      _isolate = await Isolate.spawn(_workerMain, [port.sendPort, paths]);
      await ready.future.timeout(const Duration(seconds: 90));
      if (_closed) throw StateError('Speech engine closed');
    } catch (_) {
      _worker?.send(['dispose']);
      _worker = null;
      _isolate?.kill(priority: Isolate.beforeNextEvent);
      _isolate = null;
      await _subscription?.cancel();
      port.close();
      rethrow;
    }
  }

  Future<void> _command(String name) async {
    final worker = _worker;
    if (_closed || worker == null) throw StateError('Model not ready');
    final id = ++_nextId;
    final c = Completer<void>();
    _requests[id] = c;
    worker.send([name, id]);
    try { await c.future.timeout(const Duration(seconds: 90)); }
    finally { _requests.remove(id); }
  }
  Future<void> start() async { await _command('start'); queued = 0; }
  Future<void> finish() => _command('finish');
  void accept(Float32List samples) {
    final worker = _worker;
    if (_closed || worker == null || samples.isEmpty) return;
    queued++;
    worker.send(['audio', samples, DateTime.now().millisecondsSinceEpoch]);
  }

  void dispose() {
    if (_closed) return;
    _closed = true;
    _worker?.send(['dispose']);
    _worker = null;
    for (final request in _requests.values) {
      if (!request.isCompleted) request.completeError(StateError('Speech engine closed'));
    }
    _requests.clear();
    unawaited(_subscription?.cancel() ?? Future<void>.value());
    _port?.close();
    unawaited(_events.close());
    // Dispose in the worker after any in-flight native inference finishes.
  }
}

// For SentencePiece-style vocabularies, find a valid token path. This is
// a dictionary segmentation, not the original tokenizer's probability model.
// Skip unsupported words rather than sending invalid token IDs to native code.
Future<String> _writeHotwords(String tokenPath, String output, List<String> vocabulary) async {
  try {
    final tokens = <String>{};
    for (final line in await File(tokenPath).readAsLines()) {
      final m = RegExp(r'^(.*?)\s+\d+\s*$').firstMatch(line);
      if (m != null) tokens.add(m.group(1)!);
    }
    if (!tokens.any((t) => t.startsWith('▁'))) return '';
    final maxLength = tokens.fold<int>(0, (n, t) => t.length > n ? t.length : n);
    List<String>? encode(String word) {
      final text = '▁$word';
      final best = <int, List<String>>{text.length: []};
      for (var i = text.length - 1; i >= 0; i--) {
        for (var j = i + 1; j <= text.length && j - i <= maxLength; j++) {
          final token = text.substring(i, j);
          if (!tokens.contains(token) || !best.containsKey(j)) continue;
          final next = [token, ...best[j]!];
          if (!best.containsKey(i) || next.length < best[i]!.length) best[i] = next;
        }
      }
      return best[0];
    }
    const defaults = E555OfflineSpeech.businessWords;
    final lines = <String>{};
    for (final phrase in [...defaults, ...vocabulary.take(40)]) {
      final clean = phrase.trim();
      if (!RegExp(r'^[a-zA-Z][a-zA-Z ]{1,59}$').hasMatch(clean)) continue;
      final title = clean.split(RegExp(r'\s+')).map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase()).join(' ');
      for (final spelling in {clean.toLowerCase(), clean.toUpperCase(), clean, title}) {
        final result = <String>[];
        var valid = true;
        for (final w in spelling.split(RegExp(r'\s+'))) {
          final pieces = encode(w);
          if (pieces == null) { valid = false; break; }
          result.addAll(pieces);
        }
        if (valid && result.isNotEmpty) lines.add(result.join(' '));
      }
    }
    if (lines.isEmpty) return '';
    await File(output).writeAsString('${lines.join('\n')}\n', flush: true);
    print('E-555 V8F hotword paths: ${lines.length} (${File(output).uri.pathSegments.last})');
    return output;
  } catch (_) { return ''; }
}

// Independent final-pass isolate. Streaming never waits for native final decode.
void _finalWorker(List<dynamic> args) {
  final out = args[0] as SendPort;
  final p = (args[1] as List).cast<String>();
  sherpa.OfflineRecognizer? verifier;
  try {
    sherpa.initBindings();
    verifier = sherpa.OfflineRecognizer(sherpa.OfflineRecognizerConfig(
      model: sherpa.OfflineModelConfig(
        transducer: sherpa.OfflineTransducerModelConfig(encoder: p[4], decoder: p[5], joiner: p[6]),
        tokens: p[7], numThreads: 2, debug: false,
      ),
      decodingMethod: p[9].isEmpty ? 'greedy_search' : 'modified_beam_search',
      maxActivePaths: 4, hotwordsFile: p[9], hotwordsScore: 1.2,
    ));
  } catch (e) { out.send(['initError', e.toString()]); return; }
  final model = verifier!;
  final port = ReceivePort();
  out.send(port.sendPort);
  port.listen((dynamic raw) {
    final m = raw as List<dynamic>;
    if (m[0] == 'dispose') { model.free(); port.close(); return; }
    if (m[0] != 'verify') return;
    final id = m[1] as int;
    final previous = m[2] as String;
    final watch = Stopwatch()..start();
    sherpa.OfflineStream? stream;
    try {
      stream = model.createStream();
      stream.acceptWaveform(samples: m[3] as Float32List, sampleRate: 16000);
      model.decode(stream);
      final text = model.getResult(stream).text.trim();
      out.send(['verified', id, text.isEmpty ? previous : text, text.isEmpty, watch.elapsedMilliseconds]);
    } catch (_) {
      out.send(['verified', id, previous, true, watch.elapsedMilliseconds]);
    } finally { stream?.free(); }
  });
}

Future<void> _workerMain(List<dynamic> args) async {
  final out = args[0] as SendPort;
  final p = (args[1] as List).cast<String>();
  sherpa.OnlineRecognizer? live;
  final verifierPort = ReceivePort();
  final verifierReady = Completer<SendPort>();
  SendPort? verifier;
  Isolate? verifierIsolate;
  // Every endpoint is assigned an ID. Final results arrive in FIFO order.
  final pending = <int, String>{};
  final completed = <int, List<dynamic>>{};
  int nextDelivery = 1;
  int? finishId;
  bool disposed = false;
  void finishIfReady() {
    if (finishId != null && pending.isEmpty) {
      out.send(['reply', finishId!, true]); finishId = null;
    }
  }
  void deliver(int id, List<dynamic> message) {
    completed[id] = message;
    while (completed.containsKey(nextDelivery)) {
      out.send(completed.remove(nextDelivery)!); nextDelivery++;
    }
  }
  final verifierSub = verifierPort.listen((dynamic raw) {
    if (raw is SendPort) {
      if (!verifierReady.isCompleted) verifierReady.complete(raw);
      return;
    }
    final m = raw as List<dynamic>;
    if (m[0] == 'initError') {
      if (!verifierReady.isCompleted) verifierReady.completeError(StateError('${m[1]}'));
      return;
    }
    if (m[0] == 'verified' && !disposed && pending.remove(m[1]) != null) {
      deliver(m[1] as int, ['final', m[2], m[3], m[1], m[4]]);
      finishIfReady();
    }
  });
  try {
    sherpa.initBindings();
    live = sherpa.OnlineRecognizer(sherpa.OnlineRecognizerConfig(
      model: sherpa.OnlineModelConfig(
        transducer: sherpa.OnlineTransducerModelConfig(encoder: p[0], decoder: p[1], joiner: p[2]),
        tokens: p[3], numThreads: 2, debug: false,
      ),
      decodingMethod: p[8].isEmpty ? 'greedy_search' : 'modified_beam_search',
      maxActivePaths: 3, hotwordsFile: p[8], hotwordsScore: 1.2,
      enableEndpoint: true, rule1MinTrailingSilence: 3.2,
      rule2MinTrailingSilence: 1.0, rule3MinUtteranceLength: 24.0,
    ));
    verifierIsolate = await Isolate.spawn(_finalWorker, [verifierPort.sendPort, p]);
    verifier = await verifierReady.future.timeout(const Duration(seconds: 70));
  } catch (e) {
    live?.free(); verifierIsolate?.kill(); await verifierSub.cancel(); verifierPort.close();
    out.send(['initError', e.toString()]); return;
  }
  final streaming = live!;
  final commands = ReceivePort();
  sherpa.OnlineStream? stream;
  final audio = <Float32List>[];
  final preRoll = <E555AudioFrame>[];
  var frontend = E555AudioFrontend();
  bool speechStarted = false;
  int voicedRun = 0, silenceSamples = 0, clippedSamples = 0, voicedSamples = 0;
  double lastGain = 1.0;
  int total = 0, lastChange = 0, nextTurn = 0;
  int lastChunkAt = 0, lastAudibleAt = 0;
  double peak = 0.0, sumSquares = 0.0;
  String partial = '';
  bool running = false;

  void clear() {
    stream?.free(); stream = null;
    audio.clear(); total = 0; lastChange = 0; partial = '';
    lastChunkAt = 0; lastAudibleAt = 0; peak = 0; sumSquares = 0;
    preRoll.clear(); speechStarted = false; voicedRun = 0; silenceSamples = 0;
    clippedSamples = 0; voicedSamples = 0; lastGain = 1.0;
  }
  void newTurn() { clear(); stream = streaming.createStream(); }
  void decode() {
    final s = stream!;
    while (streaming.isReady(s)) { streaming.decode(s); }
    final text = streaming.getResult(s).text.trim();
    if (text != partial) { partial = text; lastChange = total; out.send(['partial', text]); }
  }
  final endpointParser = E555VoiceParser();
  String? cachedEndpointText;
  bool cachedComplete = false;
  bool looksComplete(String text) {
    if (cachedEndpointText != text) {
      cachedEndpointText = text;
      cachedComplete = endpointParser.looksComplete(text);
    }
    return cachedComplete;
  }
  void feed(E555AudioFrame frame) {
    final block = frame.samples;
    if (block.isEmpty) return;
    peak = math.max(peak, frame.peak);
    sumSquares += frame.rms * frame.rms * block.length;
    clippedSamples += frame.clipped;
    if (frame.voiced) voicedSamples += block.length;
    lastGain = frame.gain;
    audio.add(block); total += block.length;
    stream!.acceptWaveform(samples: block, sampleRate: 16000);
    decode();
  }
  void endTurn({required bool flush}) {
    if (stream == null) return;
    final stableMs = ((total - lastChange) / 16).round();
    final chunkAge = lastChunkAt == 0 ? -1 : DateTime.now().millisecondsSinceEpoch - lastChunkAt;
    if (flush && total > 0) {
      stream!.acceptWaveform(samples: Float32List(12800), sampleRate: 16000);
      stream!.inputFinished(); decode();
    }
    if (speechStarted && voicedSamples >= 3200 && total >= 4000) {
      final previous = partial;
      final id = ++nextTurn;
      final samples = Float32List(total);
      int offset = 0;
      for (final block in audio) { samples.setRange(offset, offset + block.length, block); offset += block.length; }
      out.send(['preview', previous, id, stableMs, chunkAge, lastAudibleAt]);
      final rms = total == 0 ? 0.0 : math.sqrt(sumSquares / total);
      print('E-555 V8F input $id: rms=${rms.toStringAsFixed(4)}, peak=${peak.toStringAsFixed(4)}, audioMs=${(total / 16).round()}, clipped=${(100 * clippedSamples / total).toStringAsFixed(3)}%, voicedMs=${(voicedSamples / 16).round()}, gain=${lastGain.toStringAsFixed(2)}, silenceMs=${(silenceSamples / 16).round()}');
      // Bound pending audio. If overloaded, retain preview and flag for review.
      if (pending.length >= 4) {
        deliver(id, ['final', previous, true, id, 0]);
        running = false;
        out.send(['error', 'Final verification queue full']);
      } else {
        pending[id] = previous;
        verifier!.send(['verify', id, previous, samples]);
      }
    }
    newTurn(); out.send(['ready']);
  }
  out.send(commands.sendPort);
  commands.listen((dynamic raw) {
    final m = raw as List<dynamic>;
    switch (m[0]) {
      case 'start':
        try { frontend = E555AudioFrontend(); newTurn(); running = true; out.send(['reply', m[1], true]); }
        catch (e) { out.send(['reply', m[1], false, e.toString()]); }
        break;
      case 'audio':
        try {
          if (!running || stream == null) return;
          final chunk = m[1] as Float32List;
          lastChunkAt = m[2] as int;
          final frame = frontend.process(chunk);
          if (frame.voiced) lastAudibleAt = lastChunkAt;
          if (!speechStarted) {
            // Keep 400 ms of onset context; two voiced chunks open a turn.
            // Long idle periods do not feed the recognizer or final worker.
            preRoll.add(frame);
            if (preRoll.length > 4) preRoll.removeAt(0);
            voicedRun = frame.voiced ? voicedRun + chunk.length : 0;
            if (voicedRun < 2400) return;
            speechStarted = true;
            for (final saved in preRoll) { feed(saved); }
            preRoll.clear();
          } else { feed(frame); }
          silenceSamples = frame.voiced ? 0 : silenceSamples + chunk.length;
          final endpoint = streaming.isEndpoint(stream!);
          final complete = looksComplete(partial);
          // Native endpoint is independent of the energy gate. A noisy
          // microphone can keep the heuristic voiced even during a pause.
          // Incomplete text still gets the longer stability allowance.
          final silenceLimit = complete ? 19200 : 51200;
          final nativeEnd = endpoint &&
              (partial.isEmpty ||
               (complete && (silenceSamples >= 9600 || total - lastChange >= 19200)) ||
               (!complete && total - lastChange >= 51200));
          final acousticEnd = silenceSamples >= silenceLimit;
          final lengthEnd = total >= 24 * 16000;
          if (lengthEnd || acousticEnd || nativeEnd) {
            final reason = lengthEnd ? 'max_length' :
                nativeEnd ? 'native_endpoint' : 'acoustic_silence';
            print('E-555 V8F.2 endpoint: $reason; native=$endpoint; '
                'silenceMs=${(silenceSamples / 16).round()}; '
                'audioMs=${(total / 16).round()}; complete=$complete');
            endTurn(flush: true);
          }
        } catch (e) {
          running = false; clear(); out.send(['error', e.toString()]);
        } finally { out.send(['ack']); }
        break;
      case 'finish':
        try {
          if (running) endTurn(flush: true);
          running = false; clear(); finishId = m[1] as int; finishIfReady();
        } catch (e) { running = false; clear(); out.send(['reply', m[1], false, e.toString()]); }
        break;
      case 'dispose':
        disposed = true; running = false; clear(); streaming.free();
        verifier?.send(['dispose']); unawaited(verifierSub.cancel()); verifierPort.close(); commands.close();
        break;
    }
  });
}
