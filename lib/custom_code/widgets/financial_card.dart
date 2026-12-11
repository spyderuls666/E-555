
// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart';
import 'package:flutter/material.dart' hide RepeatMode;
import '/data/e555_contrast.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/data/e555_database.dart';
import '/app_state.dart';
import '/data/e555_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:async';

class FinancialCard extends StatefulWidget {
  const FinancialCard({
    super.key,
    this.width,
    this.height,
  });

  final double? width;
  final double? height;

  @override
  State<FinancialCard> createState() =>
      _FinancialCardState();
}

class _FinancialCardState extends State<FinancialCard> {
  late Future<Map<String, int>> _summaryFuture;
  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;
  bool _reading = false;
  bool _stopping = false;

  String _spokenMoney(int cents) {
    final n = cents.abs();
    final ringgit = n ~/ 100;
    final sen = n % 100;
    return '$ringgit ringgit${sen == 0 ? '' : ' $sen sen'}';
  }

  Future<void> _readSummary(Map<String, int> summary) async {
    if (_speaking) {
      if (_stopping) return;
      setState(() { _speaking = false; _stopping = true; });
      try { await _tts.stop(); } catch (e) { debugPrint('E-555 TTS stop: $e'); }
      finally { if (mounted) setState(() => _stopping = false); }
      return;
    }
    if (_reading || _stopping || !E555Preferences.instance.textToSpeech) return;
    setState(() { _speaking = true; _reading = true; });
    try {
      final languages = await _tts.getLanguages;
      final list = languages is List ? languages.map((e) => e.toString()).toList() : <String>[];
      String? locale;
      for (final lang in list) {
        final id = lang.toLowerCase().replaceAll('_', '-');
        if (id == 'ms-my') { locale = lang; break; }
        if (locale == null && (id == 'ms' || id.startsWith('ms-'))) locale = lang;
      }
      locale ??= 'ms-MY';
      if (await _tts.isLanguageAvailable(locale) != true) {
        throw StateError('Suara Bahasa Melayu tidak tersedia');
      }
      if (!mounted || !_speaking) return;
      await _tts.setLanguage(locale);
      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);
      if (!mounted || !_speaking) return;
      final sales = summary['sales'] ?? 0, modal = summary['capital'] ?? 0, profit = summary['profit'] ?? 0;
      final result = await _tts.speak('Ringkasan hari ini. Jumlah jualan ${_spokenMoney(sales)}. Jumlah modal ${_spokenMoney(modal)}. ${profit < 0 ? 'Rugi bersih' : 'Untung bersih'} ${_spokenMoney(profit)}.');
      if (result != 1 && _speaking) throw StateError('Audio gagal dimainkan');
    } catch (e) {
      debugPrint('E-555 TTS error: $e');
      if (mounted && _speaking) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Audio Bahasa Melayu tidak dapat dimainkan. Semak tetapan teks-ke-suara Android.')));
    } finally {
      if (mounted) setState(() { _speaking = false; _reading = false; });
    }
  }


  static Color get green => E555Contrast.green;
  static Color get orange => E555Contrast.resolve(const Color(0xFFA16207), const Color(0xFF643900), const Color(0xFFFCD34D));

  @override
  void initState() {
    super.initState();

    _summaryFuture = _loadSummary();

    FFAppState().addListener(_refreshSummary);
  }

  @override
  void dispose() {
    FFAppState().removeListener(_refreshSummary);
    unawaited(_tts.stop().then<void>((_) {}).catchError((Object e) { debugPrint('E-555 TTS stop: $e'); }));
    super.dispose();
  }

  // REFRESH DATA

  void _refreshSummary() {
    if (!mounted) return;

    setState(() {
      _summaryFuture = _loadSummary();
    });
  }

  // CHECK TODAY'S DATE

  bool _isToday(DateTime date, DateTime now) {
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  // LOAD REAL DATA FROM SQLITE

  Future<Map<String, int>> _loadSummary() async {
    final records =
        await E555Database.instance.getTransactions();

    final now = DateTime.now();

    int salesCents = 0;
    int capitalCents = 0;

    for (final record in records) {
      final date = record['date'] as DateTime;

      if (!_isToday(date.toLocal(), now)) {
        continue;
      }

      final amount =
          ((record['amount'] as num) * 100).round();

      if (record['type'] == 'Jualan') {
        salesCents += amount;
      } else if (record['type'] == 'Modal') {
        capitalCents += amount;
      }
    }

    final profitCents = salesCents - capitalCents;

    debugPrint(
      'E-555 Summary: '
      'Jualan RM ${(salesCents / 100).toStringAsFixed(2)}, '
      'Modal RM ${(capitalCents / 100).toStringAsFixed(2)}, '
      'Untung RM ${(profitCents / 100).toStringAsFixed(2)}',
    );

    return {
      'sales': salesCents,
      'capital': capitalCents,
      'profit': profitCents,
    };
  }

  // FORMAT CURRENCY

  String _money(int cents) {
    return 'RM ${(cents.abs() / 100).toStringAsFixed(2)}';
  }

  // FINANCIAL CARD

  Widget _buildSummary(Map<String, int> summary) {
    final sales = summary['sales'] ?? 0;
    final capital = summary['capital'] ?? 0;
    final profit = summary['profit'] ?? 0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Prestasi Hari Ini',
          style: TextStyle(
            fontSize: 14,
            color: E555Contrast.secondaryText,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          'Untung Bersih',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: E555Contrast.text,
          ),
        ),

        const SizedBox(height: 4),

        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            profit < 0
                ? '-${_money(profit)}'
                : _money(profit),
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: profit < 0
                  ? (E555Contrast.dark ? E555Contrast.red : Colors.red.shade800)
                  : E555Contrast.text,
            ),
          ),
        ),

         Divider(
          color: E555Contrast.divider,
          thickness: 1,
          height: 24,
        ),

        Row(
          mainAxisAlignment:
              MainAxisAlignment.spaceEvenly,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                   Text(
                    'Jualan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: green,
                    ),
                  ),

                  const SizedBox(height: 4),

                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '+${_money(sales)}',
                      style:  TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: green,
                      ),
                    ),
                  ),
                ],
              ),
            ),

             SizedBox(
              height: 40,
              child: VerticalDivider(
                thickness: 1,
                color: E555Contrast.divider,
              ),
            ),

            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                   Text(
                    'Modal',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: orange,
                    ),
                  ),

                  const SizedBox(height: 4),

                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '-${_money(capital)}',
                      style:  TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (E555Preferences.instance.textToSpeech) ...[
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: _stopping || (_reading && !_speaking) ? null : () => _readSummary(summary),
            icon: Icon(_speaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined),
            label: Text(_speaking ? 'Hentikan audio' : 'Dengar ringkasan', textAlign: TextAlign.center),
            style: TextButton.styleFrom(foregroundColor: green, minimumSize: const Size(0, 48)),
          ),
        ],
      ],
    );
  }

  // MAIN BUILD

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Rebuild when high contrast changes.
    return Container(
      width: widget.width,
      height: widget.height,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: E555Contrast.whiteSurface,
        border: E555Contrast.cardBorder,
        borderRadius: BorderRadius.circular(12),
      ),

      child: FutureBuilder<Map<String, int>>(
        future: _summaryFuture,
        builder: (context, snapshot) {

          if (snapshot.connectionState ==
                  ConnectionState.waiting &&
              !snapshot.hasData) {
            return  Center(
              child: CircularProgressIndicator(
                color: green,
              ),
            );
          }

          if (snapshot.hasError) {
            return Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  color: E555Contrast.dark ? E555Contrast.red : Colors.red,
                  size: 28,
                ),

                const SizedBox(height: 8),

                const Text(
                  'Gagal memuatkan rekod.',
                  textAlign: TextAlign.center,
                ),

                TextButton(
                  onPressed: _refreshSummary,
                  child: const Text('CUBA LAGI'),
                ),
              ],
            );
          }

          return _buildSummary(
            snapshot.data ??
                {
                  'sales': 0,
                  'capital': 0,
                  'profit': 0,
                },
          );
        },
      ),
    );
  }
}