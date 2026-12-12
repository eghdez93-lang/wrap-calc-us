import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';

/// Local SQLite database wrapper structured with a PostgreSQL-compatible schema.
///
/// Automatically configures `sqflite_common_ffi` on Linux/Windows/macOS desktop
/// and in unit tests, while using native `sqflite` on Android/iOS.
class AppDatabase {
  AppDatabase({
    this.databasePath,
    this.inMemory = false,
  });

  static const String tableVehicles = 'vehicles';
  static const String tableRecentQueries = 'recent_queries';
  static const int _schemaVersion = 2;
  static bool _ffiInitialized = false;

  final String? databasePath;
  final bool inMemory;

  Database? _db;
  Future<Database>? _openFuture;

  static void ensureInitialized() {
    if (_ffiInitialized) return;
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _ffiInitialized = true;
  }

  Future<Database> get database {
    if (_db != null && _db!.isOpen) return Future.value(_db!);
    return _openFuture ??= _open();
  }

  Future<Database> _open() async {
    ensureInitialized();

    final String path;
    if (inMemory) {
      path = inMemoryDatabasePath;
    } else if (databasePath != null) {
      path = databasePath!;
    } else {
      final dbDir = await getDatabasesPath();
      path = p.join(dbDir, 'wrap_calc_us.db');
    }

    final opened = await openDatabase(
      path,
      version: _schemaVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    _db = opened;
    return opened;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableVehicles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        make TEXT NOT NULL,
        model TEXT NOT NULL,
        year_start INTEGER NOT NULL,
        year_end INTEGER NOT NULL,
        trim TEXT NOT NULL DEFAULT '',
        body_style TEXT NOT NULL,
        length_in REAL NOT NULL,
        width_in REAL NOT NULL,
        height_in REAL NOT NULL,
        wheelbase_in REAL,
        source TEXT NOT NULL DEFAULT 'seed',
        notes TEXT,
        updated_at TEXT NOT NULL,
        UNIQUE(make, model, year_start, year_end, trim)
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_vehicles_make_model
      ON $tableVehicles (make COLLATE NOCASE, model COLLATE NOCASE)
    ''');

    await db.execute('''
      CREATE INDEX idx_vehicles_body_style
      ON $tableVehicles (body_style)
    ''');

    await _createRecentQueriesTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createRecentQueriesTable(db);
    }
  }

  Future<void> _createRecentQueriesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableRecentQueries (
        vehicle_id INTEGER PRIMARY KEY,
        queried_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
    _openFuture = null;
  }
}
