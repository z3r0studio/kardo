import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/models/business_card_scan.dart';
import '../domain/scan_repository.dart';

class LocalScanRepository implements ScanRepository {
  LocalScanRepository();

  static const _databaseName = 'kardo_scans.db';
  static const _tableName = 'scans';

  Database? _database;

  Future<Database> _open() async {
    if (_database != null) {
      return _database!;
    }

    final directory = await getApplicationDocumentsDirectory();
    final path = p.join(directory.path, _databaseName);

    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName(
            id TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  @override
  Future<List<BusinessCardScan>> getAll() async {
    final db = await _open();
    final rows = await db.query(
      _tableName,
      orderBy: 'updated_at DESC',
    );

    return rows
        .map(
          (row) => BusinessCardScan.fromJson(
            jsonDecode(row['payload'] as String) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  @override
  Future<void> upsert(BusinessCardScan scan) async {
    final db = await _open();
    await db.insert(
      _tableName,
      {
        'id': scan.id,
        'payload': jsonEncode(scan.toJson()),
        'updated_at': scan.updatedAt.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> upsertAll(List<BusinessCardScan> scans) async {
    final db = await _open();
    final batch = db.batch();

    for (final scan in scans) {
      batch.insert(
        _tableName,
        {
          'id': scan.id,
          'payload': jsonEncode(scan.toJson()),
          'updated_at': scan.updatedAt.millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  @override
  Future<void> delete(String id) async {
    final db = await _open();
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
