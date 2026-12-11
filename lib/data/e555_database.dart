import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'e555_item_label.dart';

class E555Database {
  E555Database._();

  static final E555Database instance = E555Database._();

  late final Future<Database> _database = _openDatabase();

  Future<Database> _openDatabase() async {
    final directory = await getDatabasesPath();

    return openDatabase(
      '$directory/e555.db',
      version: 2,
      onOpen: (db) async {
        await db.execute('CREATE TABLE IF NOT EXISTS pending_drafts (kind TEXT PRIMARY KEY, payload TEXT NOT NULL)');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            quantity INTEGER NOT NULL DEFAULT 1
              CHECK(quantity BETWEEN 1 AND 1000000000),
            source TEXT NOT NULL DEFAULT 'unknown'
              CHECK(source IN ('manual', 'voice', 'unknown')),
            amount_cents INTEGER NOT NULL
              CHECK(amount_cents > 0),
            type TEXT NOT NULL
              CHECK(type IN ('Jualan', 'Modal')),
            payment TEXT NOT NULL
              CHECK(payment IN ('Tunai', 'QR')),
            date TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_transactions_date
          ON transactions(date)
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // sqflite executes onUpgrade within a transaction.
          await db.execute("ALTER TABLE transactions ADD COLUMN quantity INTEGER NOT NULL DEFAULT 1 CHECK(quantity BETWEEN 1 AND 1000000000)");
          await db.execute("ALTER TABLE transactions ADD COLUMN source TEXT NOT NULL DEFAULT 'unknown' CHECK(source IN ('manual', 'voice', 'unknown'))");
          final rows = await db.query('transactions', columns: ['id', 'name']);
          for (final row in rows) {
            final original = row['name'] as String;
            final item = E555ItemLabel.parse(original);
            if (item.name != original.trim()) {
              await db.update('transactions', {
                'name': item.name,
                'quantity': item.quantity,
              }, where: 'id = ?', whereArgs: [row['id']]);
            }
          }
        }
      },
    );
  }

  // INITIALIZE DATABASE

  Future<void> initialize() async {
    await _database;
  }

  // PREPARE TRANSACTION DATA

  Map<String, dynamic> _prepareRecord(
    Map<String, dynamic> record,
  ) {
    final name = (record['name'] ?? '').toString().trim();

    final amount = double.tryParse(
      record['amount'].toString(),
    );

    final quantity = record['quantity'] ?? 1;
    final source = record['source'];
    if (quantity is! int || quantity < 1 || quantity > 1000000000) {
      throw ArgumentError('Kuantiti tidak sah.');
    }
    if (source != null && !['manual', 'voice', 'unknown'].contains(source)) {
      throw ArgumentError('Sumber transaksi tidak sah.');
    }

    final type = record['type'];
    final payment = record['payment'];

    if (name.isEmpty) {
      throw ArgumentError('Nama barang diperlukan.');
    }

    if (amount == null ||
        !amount.isFinite ||
        amount <= 0) {
      throw ArgumentError('Jumlah tidak sah.');
    }

    final cents = (amount * 100).round();

    if (cents <= 0) {
      throw ArgumentError('Jumlah terlalu kecil.');
    }

    if (type != 'Jualan' && type != 'Modal') {
      throw ArgumentError('Jenis transaksi tidak sah.');
    }

    if (payment != 'Tunai' && payment != 'QR') {
      throw ArgumentError('Kaedah bayaran tidak sah.');
    }

    final rawDate = record['date'];

    final DateTime date;

    if (rawDate is DateTime) {
      date = rawDate;
    } else if (rawDate is String) {
      date = DateTime.parse(rawDate);
    } else {
      date = DateTime.now();
    }

    return {
      'name': name,
      'quantity': quantity,
      if (source != null) 'source': source,
      'amount_cents': cents,
      'type': type,
      'payment': payment,
      'date': date.toLocal().toIso8601String(),
    };
  }

  // CREATE - SAVE SINGLE TRANSACTION

  Future<int> insertTransaction(
    Map<String, dynamic> record,
  ) async {
    final db = await _database;

    return db.insert(
      'transactions',
      _prepareRecord(record),
    );
  }

  // CREATE - SAVE MULTIPLE TRANSACTIONS

  Future<void> insertTransactions(
    List<Map<String, dynamic>> records, {String? clearDraft}
  ) async {
    final db = await _database;

    await db.transaction((txn) async {
      final batch = txn.batch();

      for (final record in records) {
        batch.insert(
          'transactions',
          _prepareRecord(record),
        );
      }

      await batch.commit(noResult: true);
      if (clearDraft != null) await txn.delete('pending_drafts', where: 'kind = ?', whereArgs: [clearDraft]);
    });
  }

  Future<void> saveDraft(String kind, Object? data) async {
    final db = await _database;
    if (data == null) {
      await db.delete('pending_drafts', where: 'kind = ?', whereArgs: [kind]);
    } else {
      await db.insert('pending_drafts', {'kind': kind, 'payload': jsonEncode(data, toEncodable: (v) => v is DateTime ? v.toIso8601String() : throw ArgumentError('Invalid draft'))}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<dynamic> readDraft(String kind) async {
    final db = await _database;
    final rows = await db.query('pending_drafts', where: 'kind = ?', whereArgs: [kind], limit: 1);
    return rows.isEmpty ? null : jsonDecode(rows.first['payload'] as String);
  }

  Future<void> clearDrafts() async {
    final db = await _database;
    await db.delete('pending_drafts');
  }

  Future<List<Map<String, Object?>>> backupRows() async {
    final db = await _database;
    return db.query('transactions', orderBy: 'id ASC');
  }

  // Input must already have passed the backup validator. All-or-nothing restore.
  Future<void> replaceBackupRows(List<Map<String, Object?>> rows) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('pending_drafts');
      final batch = txn.batch();
      for (final row in rows) { batch.insert('transactions', row); }
      await batch.commit(noResult: true);
    });
  }

  // READ - GET ALL TRANSACTIONS

  Future<List<Map<String, dynamic>>>
      getTransactions() async {
    final db = await _database;

    final rows = await db.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
    );

    return rows.map((row) {
      return <String, dynamic>{
        'id': row['id'],
        'name': row['name'],
        'quantity': row['quantity'],
        'source': row['source'],
        'amount':
            (row['amount_cents'] as int) / 100.0,
        'type': row['type'],
        'payment': row['payment'],
        'date': DateTime.parse(
          row['date'] as String,
        ),
      };
    }).toList();
  }

  // UPDATE - EDIT TRANSACTION

  Future<int> updateTransaction(
    int id,
    Map<String, dynamic> record,
  ) async {
    final db = await _database;

    // Editing a record must not change how it was originally captured.
    final values = _prepareRecord(record)..remove('source');
    if (!record.containsKey('quantity')) values.remove('quantity');
    return db.update(
      'transactions', values, where: 'id = ?', whereArgs: [id],
    );
  }

  // DELETE - SINGLE TRANSACTION

  Future<int> deleteTransaction(int id) async {
    final db = await _database;

    return db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // DELETE - ALL TRANSACTIONS

  Future<int> deleteAllTransactions() async {
    final db = await _database;

    return db.transaction((txn) async { await txn.delete('pending_drafts'); return txn.delete('transactions'); });
  }
}