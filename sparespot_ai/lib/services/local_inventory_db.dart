import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/rack_location.dart';
import '../models/spare_part.dart';

/// Local SQLite database (`sparespot_inventory.db`) for offline-first spare-part
/// and rack storage. Gracefully reports unavailability in headless unit-test
/// environments where platform channels are not registered.
class LocalInventoryDb {
  static final LocalInventoryDb _instance = LocalInventoryDb._internal();
  factory LocalInventoryDb() => _instance;
  LocalInventoryDb._internal();

  Database? _db;
  bool _unavailable = false;

  bool get isAvailable => _db != null && !_unavailable;

  Future<Database?> _open() async {
    if (_unavailable) return null;
    if (_db != null && _db!.isOpen) return _db;

    try {
      final dbDir = await getDatabasesPath();
      final dbPath = p.join(dbDir, 'sparespot_inventory.db');
      _db = await openDatabase(
        dbPath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE parts (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              partNumber TEXT NOT NULL,
              category TEXT NOT NULL,
              compatibleVehicles TEXT NOT NULL,
              rackId TEXT NOT NULL,
              shelfNumber INTEGER NOT NULL,
              boxNumber TEXT NOT NULL,
              quantity INTEGER NOT NULL,
              price REAL NOT NULL,
              description TEXT NOT NULL,
              imagePath TEXT,
              keywords TEXT NOT NULL,
              sortOrder INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE racks (
              rackId TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              colorHex TEXT NOT NULL,
              shelfCount INTEGER NOT NULL,
              boxesJson TEXT NOT NULL,
              sortOrder INTEGER NOT NULL
            )
          ''');
        },
      );
      return _db;
    } on MissingPluginException {
      _unavailable = true;
      debugPrint('[LocalInventoryDb] SQLite plugin unavailable (headless/test); using SharedPreferences fallback.');
      return null;
    } catch (e) {
      _unavailable = true;
      debugPrint('[LocalInventoryDb] Failed to open SQLite DB: $e');
      return null;
    }
  }

  Future<bool> initialize() async {
    final db = await _open();
    return db != null;
  }

  Future<List<SparePart>> loadAllParts() async {
    final db = await _open();
    if (db == null) return [];
    final rows = await db.query('parts', orderBy: 'sortOrder DESC');
    return rows.map(_partFromRow).toList();
  }

  Future<List<RackLocation>> loadAllRacks() async {
    final db = await _open();
    if (db == null) return [];
    final rows = await db.query('racks', orderBy: 'sortOrder ASC');
    return rows.map(_rackFromRow).toList();
  }

  Future<void> upsertPart(SparePart part, {int? sortOrder}) async {
    final db = await _open();
    if (db == null) return;
    final order = sortOrder ?? DateTime.now().microsecondsSinceEpoch;
    await db.insert(
      'parts',
      _partToRow(part, order),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertPartsBulk(List<SparePart> parts) async {
    final db = await _open();
    if (db == null || parts.isEmpty) return;
    final baseOrder = DateTime.now().microsecondsSinceEpoch;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (int i = 0; i < parts.length; i++) {
        // Reverse offset so the first item in the list gets highest sortOrder
        batch.insert(
          'parts',
          _partToRow(parts[i], baseOrder + (parts.length - i)),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> replaceAllParts(List<SparePart> parts) async {
    final db = await _open();
    if (db == null) return;
    final baseOrder = DateTime.now().microsecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.delete('parts');
      final batch = txn.batch();
      for (int i = 0; i < parts.length; i++) {
        batch.insert(
          'parts',
          _partToRow(parts[i], baseOrder - i),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> deletePart(String id) async {
    final db = await _open();
    if (db == null) return;
    await db.delete('parts', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceAllRacks(List<RackLocation> racks) async {
    final db = await _open();
    if (db == null) return;
    await db.transaction((txn) async {
      await txn.delete('racks');
      final batch = txn.batch();
      for (int i = 0; i < racks.length; i++) {
        batch.insert(
          'racks',
          _rackToRow(racks[i], i),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Map<String, Object?> _partToRow(SparePart part, int sortOrder) => {
        'id': part.id,
        'name': part.name,
        'partNumber': part.partNumber,
        'category': part.category,
        'compatibleVehicles': jsonEncode(part.compatibleVehicles),
        'rackId': part.rackId,
        'shelfNumber': part.shelfNumber,
        'boxNumber': part.boxNumber,
        'quantity': part.quantity,
        'price': part.price,
        'description': part.description,
        'imagePath': part.imagePath,
        'keywords': jsonEncode(part.keywords),
        'sortOrder': sortOrder,
      };

  SparePart _partFromRow(Map<String, Object?> row) => SparePart(
        id: row['id'] as String,
        name: row['name'] as String,
        partNumber: row['partNumber'] as String,
        category: row['category'] as String,
        compatibleVehicles: List<String>.from(
          jsonDecode(row['compatibleVehicles'] as String) as List<dynamic>,
        ),
        rackId: row['rackId'] as String,
        shelfNumber: (row['shelfNumber'] as num).toInt(),
        boxNumber: row['boxNumber'] as String,
        quantity: (row['quantity'] as num).toInt(),
        price: (row['price'] as num).toDouble(),
        description: row['description'] as String,
        imagePath: row['imagePath'] as String?,
        keywords: List<String>.from(
          jsonDecode(row['keywords'] as String) as List<dynamic>,
        ),
      );

  Map<String, Object?> _rackToRow(RackLocation rack, int sortOrder) => {
        'rackId': rack.rackId,
        'name': rack.name,
        'colorHex': rack.colorHex,
        'shelfCount': rack.shelfCount,
        'boxesJson': jsonEncode(rack.boxes.map((b) => b.toJson()).toList()),
        'sortOrder': sortOrder,
      };

  RackLocation _rackFromRow(Map<String, Object?> row) => RackLocation(
        rackId: row['rackId'] as String,
        name: row['name'] as String,
        colorHex: row['colorHex'] as String,
        shelfCount: (row['shelfCount'] as num).toInt(),
        boxes: (jsonDecode(row['boxesJson'] as String) as List<dynamic>)
            .map((e) => RackBox.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
