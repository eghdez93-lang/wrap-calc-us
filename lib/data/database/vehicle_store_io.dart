import 'package:sqflite/sqflite.dart';
import 'package:wrap_calc_us/data/database/app_database.dart';
import 'package:wrap_calc_us/data/database/vehicle_store.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

/// SQLite-backed [VehicleStore] for Android, iOS, desktop, and unit tests.
class SqliteVehicleStore implements VehicleStore {
  SqliteVehicleStore({AppDatabase? database})
      : _database = database ?? AppDatabase();

  final AppDatabase _database;

  @override
  Future<int> getVehicleCount() async {
    final db = await _database.database;
    return Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${AppDatabase.tableVehicles}',
          ),
        ) ??
        0;
  }

  @override
  Future<void> seedIfEmpty(List<Vehicle> seedVehicles) async {
    final count = await getVehicleCount();
    if (count > 0) return;

    final db = await _database.database;
    final batch = db.batch();
    for (final vehicle in seedVehicles) {
      batch.insert(
        AppDatabase.tableVehicles,
        vehicle.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<String>> getDistinctMakes() async {
    final db = await _database.database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT make
      FROM ${AppDatabase.tableVehicles}
      ORDER BY make COLLATE NOCASE ASC
    ''');
    return rows.map((r) => r['make'] as String).toList();
  }

  @override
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

  @override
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

  @override
  Future<void> deleteVehicle(int id) async {
    final db = await _database.database;
    await db.delete(
      AppDatabase.tableVehicles,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> bulkUpsert(List<Vehicle> vehicles) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final vehicle in vehicles) {
        batch.insert(
          AppDatabase.tableVehicles,
          vehicle.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> close() => _database.close();
}

VehicleStore createPlatformVehicleStore() => SqliteVehicleStore();
