import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite/sqflite.dart';

import '../../domain/models/body_style.dart';
import '../../domain/models/vehicle.dart';
import '../database/app_database.dart';
import '../services/csv_vehicle_service.dart';
import '../services/nhtsa_api_service.dart';

/// Summary returned after bulk-importing vehicles from CSV.
class CsvImportSummary {
  const CsvImportSummary({
    required this.insertedOrUpdated,
    required this.errors,
  });

  final int insertedOrUpdated;
  final List<String> errors;
}

/// Single source of truth for US vehicle dimensions stored in SQLite,
/// hydrated from the bundled US catalog seed, enriched via NHTSA vPIC,
/// and bulk-managed via CSV.
class VehicleRepository {
  VehicleRepository({
    required this._database,
    NhtsaApiService? nhtsaApiService,
    CsvVehicleService? csvService,
    Future<String> Function()? seedJsonLoader,
  })  : _nhtsaApiService = nhtsaApiService ?? NhtsaApiService(),
        _csvService = csvService ?? const CsvVehicleService(),
        _seedJsonLoader = seedJsonLoader ??
            (() => rootBundle.loadString('assets/data/us_vehicles_seed.json'));

  final AppDatabase _database;
  final NhtsaApiService _nhtsaApiService;
  final CsvVehicleService _csvService;
  final Future<String> Function() _seedJsonLoader;

  /// Seeds the SQLite database with popular US vehicles if empty.
  Future<int> initializeAndSeedIfEmpty() async {
    final db = await _database.database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${AppDatabase.tableVehicles}',
          ),
        ) ??
        0;

    if (count > 0) return count;

    final rawJson = await _seedJsonLoader();
    final decoded = jsonDecode(rawJson) as List<Object?>;
    final batch = db.batch();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    for (final entry in decoded.whereType<Map<String, Object?>>()) {
      final vehicle = Vehicle.fromMap({
        ...entry,
        'source': VehicleDataSource.seed.code,
        'updated_at': nowIso,
      });
      batch.insert(
        AppDatabase.tableVehicles,
        vehicle.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await batch.commit(noResult: true);
    return getVehicleCount();
  }

  Future<int> getVehicleCount() async {
    final db = await _database.database;
    return Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${AppDatabase.tableVehicles}',
          ),
        ) ??
        0;
  }

  Future<List<String>> getDistinctMakes() async {
    final db = await _database.database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT make
      FROM ${AppDatabase.tableVehicles}
      ORDER BY make COLLATE NOCASE ASC
    ''');
    return rows.map((r) => r['make'] as String).toList();
  }

  /// Queries vehicles with optional text search (make, model, trim, year),
  /// make filter, and body-style filter.
  Future<List<Vehicle>> searchVehicles({
    String? query,
    String? make,
    BodyStyle? bodyStyle,
  }) async {
    final db = await _database.database;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (make != null && make.trim().isNotEmpty) {
      whereClauses.add('LOWER(make) = LOWER(?)');
      whereArgs.add(make.trim());
    }

    if (bodyStyle != null) {
      whereClauses.add('body_style = ?');
      whereArgs.add(bodyStyle.code);
    }

    if (query != null && query.trim().isNotEmpty) {
      final tokens = query
          .trim()
          .split(RegExp(r'\s+'))
          .where((t) => t.isNotEmpty)
          .toList();
      for (final token in tokens) {
        final yearMaybe = int.tryParse(token);
        if (yearMaybe != null && yearMaybe >= 1950 && yearMaybe <= 2100) {
          whereClauses.add(
            '(year_start <= ? AND year_end >= ? OR make LIKE ? OR model LIKE ? OR trim LIKE ?)',
          );
          final pattern = '%$token%';
          whereArgs.addAll([yearMaybe, yearMaybe, pattern, pattern, pattern]);
        } else {
          final pattern = '%$token%';
          whereClauses.add(
            '(make LIKE ? OR model LIKE ? OR trim LIKE ? OR notes LIKE ?)',
          );
          whereArgs.addAll([pattern, pattern, pattern, pattern]);
        }
      }
    }

    final rows = await db.query(
      AppDatabase.tableVehicles,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'make COLLATE NOCASE ASC, model COLLATE NOCASE ASC, year_end DESC',
    );

    return rows.map(Vehicle.fromMap).toList();
  }

  /// Inserts a new vehicle or updates an existing record.
  Future<Vehicle> upsertVehicle(Vehicle vehicle) async {
    final db = await _database.database;
    final stamped = vehicle.copyWith(updatedAt: DateTime.now().toUtc());

    if (stamped.id != null) {
      await db.update(
        AppDatabase.tableVehicles,
        stamped.toMap(),
        where: 'id = ?',
        whereArgs: [stamped.id],
      );
      return stamped;
    }

    final id = await db.insert(
      AppDatabase.tableVehicles,
      stamped.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return stamped.copyWith(id: id);
  }

  Future<void> deleteVehicle(int id) async {
    final db = await _database.database;
    await db.delete(
      AppDatabase.tableVehicles,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Parses CSV text and upserts all valid rows into SQLite inside a transaction.
  Future<CsvImportSummary> importFromCsv(String rawCsv) async {
    final parsed = _csvService.parseCsv(rawCsv);
    if (parsed.vehicles.isEmpty) {
      return CsvImportSummary(insertedOrUpdated: 0, errors: parsed.errors);
    }

    final db = await _database.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final vehicle in parsed.vehicles) {
        batch.insert(
          AppDatabase.tableVehicles,
          vehicle.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });

    return CsvImportSummary(
      insertedOrUpdated: parsed.vehicles.length,
      errors: parsed.errors,
    );
  }

  Future<String> exportAllToCsv() async {
    final all = await searchVehicles();
    return _csvService.exportCsv(all);
  }

  /// Searches the live official US NHTSA vPIC database by Make and Year.
  Future<List<NhtsaModelResult>> searchNhtsaModels({
    required String make,
    required int year,
  }) {
    return _nhtsaApiService.fetchModelsForMakeYear(make: make, year: year);
  }

  /// Decodes a 17-character US VIN via NHTSA vPIC.
  Future<NhtsaVinResult> decodeNhtsaVin(String vin) {
    return _nhtsaApiService.decodeVin(vin);
  }

  void dispose() {
    _nhtsaApiService.dispose();
  }
}
