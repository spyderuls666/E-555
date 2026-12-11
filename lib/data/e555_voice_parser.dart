import 'dart:math' as math;

/// Local transaction parsing and dual-model reconciliation. No Flutter or network.
class E555VoiceParser {
  E555VoiceParser({Iterable<String> vocabulary = const []})
      : vocabulary = <String>{...vocabulary};
  final Set<String> vocabulary;

  List<Map<String, dynamic>> drafts(String text) {
    final normalized = normalizeSpeech(text);
    final candidate = normalized.toLowerCase();
    // A fragment such as "QR" or "RM3" alone is not a new transaction.
    // Never attach money to a previous item automatically across utterances.
    if (!_command.hasMatch(candidate) && !_currency.hasMatch(candidate)) return [];
    return parseTransactions(normalized).where((r) =>
      (r['name'] as String).isNotEmpty || (r['type'] as String).isNotEmpty).map((r) {
      r['_spoken'] = normalized;
      return r;
    }).toList();
  }

  String _nameKey(String value) => value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  int _distance(String a, String b) {
    var row = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final next = <int>[i];
      for (var j = 1; j <= b.length; j++) {
        next.add(math.min(math.min(next[j - 1] + 1, row[j] + 1),
            row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)));
      }
      row = next;
    }
    return row.last;
  }

  // Suggestions only. Never replace an unfamiliar name silently.
  List<String> _suggestNames(List<String> recognized) {
    final ranked = <MapEntry<String, int>>[];
    for (final item in vocabulary) {
      final key = _nameKey(item);
      if (key.length < 4 || key.length > 60 || _payment.hasMatch(item.toLowerCase())) continue;
      int best = 1000;
      for (final raw in recognized) {
        final words = raw.toLowerCase().split(RegExp(r'\s+'));
        final variants = <String>{_nameKey(raw)};
        if (words.length > 1) {
          for (var i = 0; i < words.length; i++) {
            for (var j = i + 1; j <= words.length; j++) {
              variants.add(_nameKey(words.sublist(i, j).join(' ')));
            }
          }
        }
        for (final v in variants) {
          if (v.length < 4 || (v.length - key.length).abs() > 3) continue;
          best = math.min(best, _distance(v, key));
          final sv = _soundKey(v), sk = _soundKey(key);
          if (sv.length >= 4 && sk.length >= 4 && _distance(sv, sk) <= 1) best = math.min(best, 2);
        }
      }
      if (best <= (key.length >= 8 ? 3 : 1)) ranked.add(MapEntry(item, best));
    }
    ranked.sort((a, b) => a.value.compareTo(b.value));
    return ranked.take(3).map((e) => formatName(e.key)).toList();
  }

  // Match records individually, using independent evidence. Never concatenate
  // two candidate lists or silently correct a genuine monetary disagreement.
  int _matchScore(Map<String, dynamic> a, Map<String, dynamic> b) {
    final x = _nameKey(a['name'] as String), y = _nameKey(b['name'] as String);
    final exact = x.isNotEmpty && x == y;
    final similar = x.length >= 4 && y.length >= 4 &&
        (_distance(x, y) <= (math.max(x.length, y.length) >= 8 ? 3 : 1) ||
        _soundKey(x) == _soundKey(y));
    final ap = a['amount'] as num, bp = b['amount'] as num;
    final sameMoney = (ap > 0 && bp > 0 && ap == bp) ||
        (ap > 0 && ap == b['_amountHint']) || (bp > 0 && bp == a['_amountHint']);
    final sameType = a['type'] != '' && a['type'] == b['type'];
    final samePay = a['payment'] != '' && a['payment'] == b['payment'];
    if (!exact && !similar && !(sameMoney && sameType && samePay)) return 0;
    return (exact ? 12 : similar ? 7 : 0) + (sameMoney ? 5 : 0) +
        (sameType ? 2 : 0) + (samePay ? 2 : 0) +
        (a['_quantityExplicit'] == true && b['_quantityExplicit'] == true && a['quantity'] == b['quantity'] ? 2 : 0);
  }

  String _soundKey(String value) => value.toLowerCase()
      .replaceAll('ch', 'c').replaceAll('sh', 's')
      .replaceAll(RegExp(r'[aeiou]'), '')
      .replaceAllMapped(RegExp(r'(.)\1+'), (m) => m.group(1)!)
      .replaceAll(RegExp(r'[hr]$'), '');

  List<Map<String, dynamic>> reconcileDrafts(
      List<Map<String, dynamic>> live, List<Map<String, dynamic>> finalPass,
      String finalText, {required bool fallback}) {
    final baseIsLive = live.length > finalPass.length;
    final base = baseIsLive ? live : finalPass;
    final other = baseIsLive ? finalPass : live;
    final chosen = base.map((r) => Map<String, dynamic>.from(r)).toList();
    final matches = <int, int>{};
    final used = <int>{};
    if (!fallback) {
      // Mutual unique best match, including when segment counts differ.
      // Ambiguous repeated items remain pending human review.
      for (var i = 0; i < base.length; i++) {
        int best = 0; int? jBest; bool tie = false;
        for (var j = 0; j < other.length; j++) {
          final score = _matchScore(base[i], other[j]);
          if (score > best) { best = score; jBest = j; tie = false; }
          else if (score > 0 && score == best) { tie = true; }
        }
        if (jBest == null || tie || used.contains(jBest)) continue;
        final j = jBest;
        bool unique = true;
        for (var k = 0; k < base.length; k++) {
          if (k != i && _matchScore(base[k], other[j]) >= best) { unique = false; break; }
        }
        if (unique) { matches[i] = j; used.add(j); }
      }
    }
    final countMismatch = live.length != finalPass.length;
    // If either list has unmatched candidates, ensure the batch cannot be
    // saved without reviewing possible missing/extra records. Do not invent
    // additional rows or zero fields that independently agree.
    final segmentationRisk = countMismatch || matches.length != chosen.length;
    for (var i = 0; i < chosen.length; i++) {
      final next = chosen[i];
      final notes = <String>[];
      final names = <String>[next['name'] as String];
      final j = matches[i];
      if (j != null && !fallback) {
        final old = other[j];
        names.add(old['name'] as String);
        final a = old['amount'] as num, b = next['amount'] as num;
        final ah = old['_amountHint'] as num?, bh = next['_amountHint'] as num?;
        if (a > 0 && b > 0) {
          if (a != b) { next['amount'] = 0.0; notes.add('Jumlah RM'); }
        } else if (a > 0 || b > 0) {
          final explicit = a > 0 ? a : b;
          final hint = a > 0 ? bh : ah;
          // A matching bare numeric hint can corroborate explicit currency.
          // A missing/contradictory hint cannot authorize a payment amount.
          next['amount'] = hint != null && hint != explicit ? 0.0 : explicit;
          if (hint != explicit) notes.add('Jumlah RM');
        } else { next['amount'] = 0.0; notes.add('Jumlah RM'); }
        for (final field in ['payment', 'type']) {
          if (old[field] != next[field]) {
            if (next[field] == '') { next[field] = old[field]; }
            else if (old[field] != '') { next[field] = ''; }
            notes.add(field == 'payment' ? 'Kaedah bayaran' : 'Jenis transaksi');
          }
        }
        final aq = old['quantity'] as int, bq = next['quantity'] as int;
        if (aq != bq || aq <= 0 || bq <= 0) {
          next['quantity'] = 0; notes.add('Kuantiti');
        }
        // If quantity was omitted in both passes, keep default 1, except when
        // the amount itself is ambiguous and could have absorbed quantity.
        if (notes.contains('Jumlah RM') && (ah != null || bh != null) &&
            (old['_quantityExplicit'] != true || next['_quantityExplicit'] != true)) {
          next['quantity'] = 0; notes.add('Kuantiti');
        }
        if (_nameKey(old['name'] as String) != _nameKey(next['name'] as String)) {
          notes.add('Nama barang');
          // Prefer exact known catalogue spelling when one pass actually
          // recognized it; still request confirmation of the disagreement.
          final oldKnown = vocabulary.any((v) => _nameKey(v) == _nameKey(old['name'] as String));
          final nextKnown = vocabulary.any((v) => _nameKey(v) == _nameKey(next['name'] as String));
          if (oldKnown && !nextKnown) next['name'] = old['name'];
        }
        next['_liveSpoken'] = baseIsLive ? next['_spoken'] : old['_spoken'];
        next['_amountOptions'] = <num>{if (a > 0) a, if (b > 0) b}.toList();
        next['_quantityOptions'] = <int>{if (aq > 0) aq, if (bq > 0) bq}.toList();
      } else {
        // Keep visible candidate values, but nothing unverified can be saved.
        notes.add('Semua maklumat');
        if (fallback) next['amount'] = 0.0;
        if (live.isNotEmpty) next['_liveSpoken'] = live.first['_spoken'];
      }
      if (segmentationRisk && (j == null || other.length > used.length)) {
        notes.add('Bilangan rekod berbeza');
      }
      // At least one unmatched row will require confirmation when counts differ.
      // Even agreement between both recognizers is not independent evidence
      // of quantity: e.g. spoken 'tiga RM9' can become '39' in both passes.
      // Do not split arbitrary numbers; retain the raw candidate and ask the
      // user to explicitly enter the quantity and total. Applies to genuine
      // multi-digit totals as well when no explicit count was recognized.
      final otherRecord = j == null ? null : other[j];
      final hasExplicitQuantity = next['_quantityExplicit'] == true ||
          otherRecord?['_quantityExplicit'] == true;
      final candidateAmount = next['amount'] as num;
      final candidateHint = next['_amountHint'] as num?;
      final otherHint = otherRecord?['_amountHint'] as num?;
      final rawAmount = base[i]['amount'] as num;
      final options = <num>{
        ...((next['_amountOptions'] as List?)?.cast<num>() ?? <num>[]),
        if (candidateAmount > 0) candidateAmount,
        if (rawAmount > 0) rawAmount,
        if (candidateHint != null && candidateHint > 0) candidateHint,
        if (otherHint != null && otherHint > 0) otherHint,
      };
      if (!hasExplicitQuantity && options.any((value) => value >= 10)) {
        next['_amountOptions'] = options.toList();
        next['_quantityOptions'] = <int>[];
        if (j != null) { next['amount'] = 0.0; next['quantity'] = 0; }
        notes.addAll(['Jumlah RM', 'Kuantiti', 'Nombor mungkin bercantum']);
      }
      final suggestions = _suggestNames(names);
      if (suggestions.isNotEmpty && !suggestions.any((n) => _nameKey(n) == _nameKey(next['name'] as String))) {
        notes.add('Nama barang');
      }
      next['_suggestions'] = <String>{...suggestions, ...names.where((n) => n.isNotEmpty)}.take(5).toList();
      next['_review'] = notes.toSet().toList();
      next['_finalSpoken'] = finalText;
    }
    return chosen;
  }

  // Only a full draft is eligible for the fast endpoint. Bare numeric
  // hints are allowed for timing, not for financial authorization.
  bool looksComplete(String text) {
    final t = normalizeSpeech(text).toLowerCase().trim();
    if (t.isEmpty || trailingCommand(t) != null ||
        RegExp(r'\b(?:dan|kemudian|and|then)\s*[.!?,;]*$').hasMatch(t)) return false;
    final rows = drafts(t);
    return rows.isNotEmpty && rows.every((r) =>
        (r['name'] as String).isNotEmpty &&
        (r['type'] as String).isNotEmpty &&
        (r['payment'] as String).isNotEmpty &&
        (r['quantity'] as int) > 0 &&
        ((r['amount'] as num) > 0 || (r['_amountHint'] as num? ?? 0) > 0));
  }

  // A bare trailing verb is a potential unfinished next transaction.
  // Never inherit the type from an already complete previous record.
  String? trailingCommand(String text) {
    final t = normalizeSpeech(text).toLowerCase().replaceFirst(RegExp(r'[.!?,;]+$'), '').trim();
    final matches = _command.allMatches(t).toList();
    if (matches.isEmpty || matches.last.end != t.length) return null;
    final command = matches.last.group(0)!;
    return ['jualan', 'jual', 'dijual', 'sell', 'sold', 'sale'].contains(command) ? 'jual' : 'beli';
  }

  String? agreedContinuation(String live, String end) {
    final a = trailingCommand(live), b = trailingCommand(end);
    return a != null && a == b ? a : null;
  }

  // Cross-segment continuation is allowed ONLY after a shared trailing
  // explicit command. Preserve one candidate for human review, never save
  // it automatically and never merge money into a completed record.
  Map<String, dynamic>? continuationDraft(String command, String live, String end,
      {required bool fallback}) {
    if (fallback || !['jual', 'beli'].contains(command)) return null;
    if (live.trim().isEmpty || end.trim().isEmpty ||
        _command.hasMatch(live.toLowerCase()) || _command.hasMatch(end.toLowerCase())) return null;
    final a = drafts('$command $live'), b = drafts('$command $end');
    if (a.length != 1 || b.length != 1) return null;
    bool hasEvidence(Map<String, dynamic> r) =>
        (r['name'] as String).isNotEmpty && (r['payment'] as String).isNotEmpty &&
        ((r['amount'] as num) > 0 || (r['_amountHint'] as num? ?? 0) > 0);
    if (!hasEvidence(a.single) || !hasEvidence(b.single) || _matchScore(a.single, b.single) == 0) return null;
    final r = reconcileDrafts(a, b, '$command $end', fallback: false).single;
    r['_review'] = <String>{...(r['_review'] as List).cast<String>(), 'Sambungan ayat'}.toList();
    return r;
  }

  String reviewMessage(Map<String, dynamic> record) {
    final fields = <String>{...((record['_review'] as List?)?.cast<String>() ?? <String>[])};
    if ((record['name'] as String).trim().isEmpty) fields.add('Nama barang');
    if ((record['quantity'] as int) <= 0) fields.add('Kuantiti');
    if ((record['amount'] as num) <= 0) fields.add('Jumlah RM');
    if ((record['payment'] as String).isEmpty) fields.add('Kaedah bayaran');
    if ((record['type'] as String).isEmpty) fields.add('Jenis transaksi');
    return fields.isEmpty ? '' : 'Semak: ${fields.join(', ')}';
  }

  bool isOrphanFragment(String text) {
    final normalized = normalizeSpeech(text).toLowerCase();
    return !_command.hasMatch(normalized) &&
        (_payment.hasMatch(normalized) || _currency.hasMatch(normalized));
  }

  // Malay transaction parser: rules, not a generative AI model.
  static const Map<String, int> units = {
    'kosong': 0, 'sifar': 0, 'satu': 1, 'dua': 2, 'tiga': 3,
    'empat': 4, 'lima': 5, 'enam': 6, 'tujuh': 7, 'lapan': 8,
    'sembilan': 9, 'sepuluh': 10, 'sebelas': 11,
    'zero': 0, 'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
    'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10, 'eleven': 11,
    'twelve': 12, 'thirteen': 13, 'fourteen': 14, 'fifteen': 15,
    'sixteen': 16, 'seventeen': 17, 'eighteen': 18, 'nineteen': 19,
    'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50,
    'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
  };

  int? smallNumber(List<String> words) {
    if (words.isEmpty) return null;
    if (words.length == 1) return units[words.first] ?? int.tryParse(words.first);
    if (words.length == 2) {
      final tens = units[words[0]], ones = units[words[1]];
      if (tens != null && tens >= 20 && tens <= 90 && tens % 10 == 0 && ones != null && ones >= 1 && ones <= 9) return tens + ones;
    }
    if (words.length == 2 && words[1] == 'belas') {
      final digit = units[words[0]];
      if (digit != null && digit >= 2 && digit <= 9) return 10 + digit;
    }
    if ((words.length == 2 || words.length == 3) && words[1] == 'puluh') {
      final tens = units[words[0]];
      final ones = words.length == 3 ? units[words[2]] : 0;
      if (tens != null && tens >= 2 && tens <= 9 && ones != null && ones >= 0 && ones <= 9) return tens * 10 + ones;
    }
    return null;
  }

  int? wholeNumber(List<String> words) {
    if (words.isEmpty) return null;
    final tokens = words.map((w) => w == 'hundred' ? 'ratus' : w == 'thousand' ? 'ribu' : w).toList();
    // 'one hundred and five' is accepted only after a scale word.
    for (int i = tokens.length - 2; i > 0; i--) {
      if (tokens[i] == 'and' && ['ratus', 'ribu'].contains(tokens[i - 1])) tokens.removeAt(i);
    }
    if (tokens.first == 'seribu') tokens..removeAt(0)..insertAll(0, ['satu', 'ribu']);
    final thousand = tokens.indexOf('ribu');
    if (thousand > 0) {
      final head = wholeNumber(tokens.sublist(0, thousand));
      final tail = thousand == tokens.length - 1 ? 0 : wholeNumber(tokens.sublist(thousand + 1));
      if (head == null || tail == null || head <= 0 || head > 999 || tail >= 1000) return null;
      return head * 1000 + tail;
    }
    if (tokens.first == 'seratus') tokens..removeAt(0)..insertAll(0, ['satu', 'ratus']);
    if (tokens.length >= 2 && tokens[1] == 'ratus') {
      final hundreds = units[tokens[0]];
      if (hundreds == null || hundreds < 1 || hundreds > 9) return null;
      if (tokens.length == 2) return hundreds * 100;
      final remainder = smallNumber(tokens.sublist(2));
      if (remainder == null || remainder > 99) return null;
      return hundreds * 100 + remainder;
    }
    return smallNumber(tokens);
  }

  double? parseAmount(String value) {
    final cleaned = value.trim().replaceAll(RegExp(r'(?<=[a-z])-(?=[a-z])'), ' ');
    if (RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(cleaned)) {
      return double.tryParse(cleaned.replaceAll(',', '.'));
    }
    return wholeNumber(cleaned.split(RegExp(r'\s+')))?.toDouble();
  }

  bool isNumberWord(String word) => units.containsKey(word) ||
      const ['belas', 'puluh', 'ratus', 'seratus', 'ribu', 'seribu', 'hundred', 'thousand', 'and'].contains(word) ||
      RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(word);

  String formatName(String value) => value.trim().split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}').join(' ');

  // Explicit transaction verbs are reliable boundaries, even without pauses.
  static final _command = RegExp(r'\b(jualan|jual|dijual|beli|belian|dibeli|modal|kos|sell|sold|sale|buy|bought|purchase|cost)\b');
  static final _payment = RegExp(r'\b(tunai|cash|qr(?:\s+code)?|q\s+r|duit\s*now|kiu\s+ar|kyu\s+ar|q\s*[-.]\s*r|qr\s+pay)\b');
  static final _currency = RegExp(r'\brm(?=\s|\d)|\bringgit\b');

  String normalizeSpeech(String text) => text
      .replaceAll(RegExp(r'\bR\.?\s*M\.?(?=\s|\d)', caseSensitive: false), 'RM')
      .replaceAll(RegExp(r'\bQ[.\s-]+R\.?(?=\s|$|[,!?])', caseSensitive: false), 'QR')
      .replaceAllMapped(RegExp(r'\bRM\s*(\d+(?:[.,]\d{1,2})?)\s+ringgit\b(?!\s+(?:[a-z]+\s+)*sen\b)', caseSensitive: false), (m) => 'RM${m.group(1)}')
      .replaceAllMapped(RegExp(r'\b(satu|dua|tiga|empat|lima|enam|tujuh|lapan|sembilan|one|two|three|four|five)(cawan|unit|bungkus|biji|cup|cups)\b', caseSensitive: false), (m) => '${m.group(1)} ${m.group(2)}')
      .replaceAllMapped(RegExp(r'\b(satu|dua|tiga|empat|lima|enam|tujuh|lapan|sembilan|one|two|three|four|five|six|seven|eight|nine)(\d+)(?=\s+(?:tunai|cash|qr)\b)', caseSensitive: false), (m) => '${m.group(1)} ${m.group(2)}')
      .replaceAll(RegExp(r'(?<=[a-zA-Z])-(?=[a-zA-Z])'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  String cleanPart(String text) => text.trim()
      .replaceFirst(RegExp(r'^(?:dan\b|kemudian\b|&|[,;.!?])+\s*'), '')
      .replaceFirst(RegExp(r'(?:\s+(?:dan|kemudian|and|then)|\s*&|[,;.!?])+\s*$'), '')
      .trim();

  List<Map<String, dynamic>> parseTransactions(String speech) {
    final text = normalizeSpeech(speech).toLowerCase();
    if (text.isEmpty) return [];
    final chunks = <String>[];
    int start = 0;
    for (final match in _command.allMatches(text)) {
      if (match.start == 0) continue;
      final before = cleanPart(text.substring(start, match.start));
      // Do not split a product name merely because it contains a command word.
      // A preceding money expression or a clear conjunction is the boundary.
      if (_currency.hasMatch(before) || _payment.hasMatch(before) ||
          RegExp(r'(?:\b(?:dan|kemudian|and|then)\s*|[&;]\s*)$')
              .hasMatch(text.substring(start, match.start))) {
        if (before.isNotEmpty) chunks.add(before);
        start = match.start;
      }
    }
    final tail = cleanPart(text.substring(start));
    if (tail.isNotEmpty) chunks.add(tail);

    // Support shorthand: 'jual ayam RM5 tunai, daging RM6 QR'.
    // Require money on both sides; a comma between quantity and RM is not a split.
    final pieces = <String>[];
    for (final chunk in chunks) {
      var remaining = chunk;
      while (true) {
        int? splitAt;
        int? nextAt;
        final separators = RegExp(r'\s+(?:dan|kemudian|and|then)\s+|\s*&\s*|[,;]\s+|[.!?]\s+');
        for (final m in separators.allMatches(remaining)) {
          final left = cleanPart(remaining.substring(0, m.start));
          final right = cleanPart(remaining.substring(m.end));
          if (!_currency.hasMatch(left) || !_currency.hasMatch(right)) continue;
          final l = parseTransaction(left);
          final r = parseTransaction(right, inheritedType: l['type'] as String);
          final rightHasMore = _currency.allMatches(right).length > 1 &&
              !RegExp(r'^(?:rm\s*\d|ringgit\b)').hasMatch(right) &&
              RegExp(r'[a-z]').hasMatch(right.substring(0, _currency.firstMatch(right)!.start));
          if ((l['amount'] as num) > 0 && (l['name'] as String).isNotEmpty &&
              (((r['amount'] as num) > 0 && (r['name'] as String).isNotEmpty &&
              RegExp(r'[a-z]').hasMatch(r['name'] as String)) || rightHasMore)) {
            splitAt = m.start; nextAt = m.end; break;
          }
        }
        // A payment word can also mark a boundary in unpunctuated STT output.
        if (splitAt == null) {
          for (final m in _payment.allMatches(remaining)) {
            final left = cleanPart(remaining.substring(0, m.end));
            final right = cleanPart(remaining.substring(m.end));
            if (!_currency.hasMatch(left) || !_currency.hasMatch(right)) continue;
            final l = parseTransaction(left);
            final r = parseTransaction(right, inheritedType: l['type'] as String);
            if ((l['amount'] as num) > 0 && (r['amount'] as num) > 0 &&
                (r['name'] as String).isNotEmpty && RegExp(r'[a-z]').hasMatch(r['name'] as String)) {
              splitAt = m.end; nextAt = m.end; break;
            }
          }
        }
        if (splitAt == null || nextAt == null) break;
        pieces.add(cleanPart(remaining.substring(0, splitAt)));
        remaining = cleanPart(remaining.substring(nextAt));
      }
      if (remaining.isNotEmpty) pieces.add(remaining);
    }
    final result = <Map<String, dynamic>>[];
    String inheritedType = '';
    for (final part in pieces) {
      final record = parseTransaction(part, inheritedType: inheritedType);
      inheritedType = record['type'] as String;
      result.add(record);
    }
    return result;
  }

  // Extract a positive whole quantity at the beginning or end of an item name.
  // Explicit invalid quantities (zero, fractional with unit) require correction.
  Map<String, dynamic> extractQuantity(String rawName) {
    var name = rawName.replaceAll(RegExp(r'[,;]'), ' ')
        .replaceFirst(RegExp(r'\s+(?:jumlah|harga|total|sebanyak)\s*$'), '')
        .replaceAll(RegExp(r'\s+'), ' ').trim();
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    const classifiers = ['unit', 'biji', 'ketul', 'bungkus', 'botol', 'pek', 'set', 'buah', 'pcs', 'helai', 'batang', 'cup', 'cups', 'piece', 'pieces', 'cawan', 'bottle', 'bottles', 'pack', 'packs', 'units'];
    int quantity = 1;
    bool explicitQuantity = false;
    int? quantityValue(List<String> tokens) {
      if (tokens.isEmpty) return null;
      final n = parseAmount(tokens.join(' '));
      if (n == null || !n.isFinite || n != n.roundToDouble() || n > 1000000000) return 0;
      return n.toInt();
    }
    if (words.isNotEmpty) {
      // Prefix quantity: '100 burger ayam' or 'seratus biji burger ayam'.
      int prefix = 0;
      while (prefix < words.length && isNumberWord(words[prefix])) { prefix++; }
      if (prefix > 0) {
        explicitQuantity = true;
        quantity = quantityValue(words.sublist(0, prefix)) ?? 0;
        if (prefix < words.length && classifiers.contains(words[prefix])) prefix++;
        name = words.sublist(prefix).join(' ');
      } else {
        // Suffix quantity: 'burger ayam 100' or 'burger ayam seratus unit'.
        int end = words.length;
        if (end > 0 && classifiers.contains(words[end - 1])) end--;
        int first = end;
        while (first > 0 && isNumberWord(words[first - 1])) { first--; }
        if (first < end) {
          explicitQuantity = true;
          quantity = quantityValue(words.sublist(first, end)) ?? 0;
          name = words.sublist(0, first).join(' ')
              .replaceFirst(RegExp(r'\s+(?:sebanyak|kuantiti|quantity)$'), '').trim();
        }
      }
    }
    return {'name': formatName(name), 'quantity': quantity, '_quantityExplicit': explicitQuantity};
  }

  Map<String, dynamic> parseTransaction(String speech, {String inheritedType = ''}) {
    String text = cleanPart(speech.toLowerCase())
        // Sentence punctuation within a draft is not part of the item name.
        // Keep decimal separators (e.g. RM5.50) intact.
        .replaceAll(RegExp(r'[.!?](?=\s|$)'), ' ')
        .replaceAll(RegExp(r'[,;]\s+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ').trim();
    String type = inheritedType, payment = '', name = '';
    double amount = 0;
    double? amountHint;
    final typeMatch = _command.matchAsPrefix(text);
    if (typeMatch != null) {
      final command = typeMatch.group(0)!;
      type = ['jualan', 'jual', 'dijual', 'sell', 'sold', 'sale'].contains(command) ? 'Jualan' : 'Modal';
      text = text.substring(typeMatch.end).trim();
    }
    final paymentMatch = RegExp(r'\b(tunai|cash|qr(?:\s+code)?|q\s+r|duit\s*now|kiu\s+ar|kyu\s+ar|q\s*[-.]\s*r|qr\s+pay)$').firstMatch(text);
    if (paymentMatch != null) {
      final value = paymentMatch.group(0)!;
      payment = value == 'tunai' || value == 'cash' ? 'Tunai' : 'QR';
      text = text.substring(0, paymentMatch.start).trim()
          .replaceFirst(RegExp(r'\s+(?:bayar|secara|guna|pakai|paid|pay|by|using|via|with)$'), '').trim();
    }
    // Do not assume a total if explicitly stated as a price per unit.
    final perUnit = RegExp(r'\b(?:seunit|sebiji|setiap\s+unit|satu\s+unit\s+harga|each|per\s+unit|per\s+cup)\b').hasMatch(text);
    final rmMatch = RegExp(r'\brm\s*(.+)$').firstMatch(text);
    if (rmMatch != null) {
      amount = parseAmount(rmMatch.group(1)!) ?? 0;
      name = text.substring(0, rmMatch.start).trim();
    } else {
      final ringgitMatch = RegExp(r'\bringgit\b').firstMatch(text);
      if (ringgitMatch != null) {
        final before = text.substring(0, ringgitMatch.start).trim();
        final after = text.substring(ringgitMatch.end).trim();
        final words = before.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        // Find a valid number suffix, longest first. This separates e.g.
        // 'burger 100 500 ringgit' into quantity 100 and total RM500.
        int numberStart = words.length;
        while (numberStart > 0 && isNumberWord(words[numberStart - 1])) { numberStart--; }
        double? ringgit;
        int amountStart = numberStart;
        for (int i = numberStart; i < words.length; i++) {
          final value = parseAmount(words.sublist(i).join(' '));
          if (value != null) { ringgit = value; amountStart = i; break; }
        }
        name = words.sublist(0, amountStart).join(' ');
        if (ringgit != null && ringgit >= 0) {
          if (after.isEmpty) {
            amount = ringgit;
          } else {
            final senMatch = RegExp(r'^(.*?)\s+(?:sen|cents?)$').firstMatch(after);
            if (senMatch != null) {
              final sen = parseAmount(senMatch.group(1)!);
              if (sen != null && sen >= 0 && sen < 100 && sen == sen.roundToDouble() && ringgit == ringgit.roundToDouble()) {
                amount = ringgit + sen / 100;
              }
            }
          }
        }
      } else {
        name = text;
        // Streaming often drops the RM marker: "dua cawan 16 QR".
        // A trailing numeric token is only an amount hint, not a valid price.
        // Do not treat it as an explicit quantity or save it as money.
        if (payment.isNotEmpty) {
          final words = text.split(RegExp(r'\s+'));
          int first = words.length;
          while (first > 0 && isNumberWord(words[first - 1])) { first--; }
          for (var i = first; i < words.length; i++) {
            if (i == 0) continue;
            final value = parseAmount(words.sublist(i).join(' '));
            if (value != null && value > 0) {
              amountHint = value;
              name = words.sublist(0, i).join(' ');
              break;
            }
          }
        }
      }
    }
    // More than one money expression in a remaining chunk is ambiguous.
    // Force review rather than silently committing the last recognized amount.
    if (perUnit || _currency.allMatches(text).length > 1) { amount = 0; amountHint = null; }
    final item = extractQuantity(name.replaceFirst(RegExp(r'\s+(?:total|jumlah|sebanyak|for|at|harga)$'), '').trim());
    return {'name': item['name'], 'quantity': item['quantity'], 'amount': amount, 'type': type,
      'payment': payment, 'date': DateTime.now(), '_amountHint': amountHint, '_quantityExplicit': item['_quantityExplicit']};
  }

  bool validRecord(Map<String, dynamic> record) {
    final amount = record['amount'];
    return ((record['_review'] as List?)?.isEmpty ?? true) &&
        (record['name'] ?? '').toString().trim().isNotEmpty &&
        record['quantity'] is int && (record['quantity'] as int) > 0 &&
        (record['quantity'] as int) <= 1000000000 &&
        amount is num && amount.isFinite && amount > 0 &&
        ['Jualan', 'Modal'].contains(record['type']) && ['Tunai', 'QR'].contains(record['payment']);
  }

}
