import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:wrap_calc_us/data/database/vehicle_store.dart';
import 'package:wrap_calc_us/data/services/csv_vehicle_service.dart';
import 'package:wrap_calc_us/data/services/nhtsa_api_service.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

/// Summary returned after bulk-importing vehicles from CSV.
class CsvImportSummary {
  const CsvImportSummary({
    required this.insertedOrUpdated,
    required this.errors,
  });

  final int insertedOrUpdated;
  final List<String> errors;
}

/// Single source of truth for US vehicle dimensions stored in [VehicleStore]
/// (SQLite on mobile/desktop, localStorage on Web), hydrated from the bundled
/// US catalog seed, enriched via NHTSA vPIC, and bulk-managed via CSV.
class VehicleRepository {
  VehicleRepository({
    VehicleStore? store,
    NhtsaApiService? nhtsaApiService,
    CsvVehicleService? csvService,
    Future<String> Function()? seedJsonLoader,
  })  : _store = store ?? createDefaultVehicleStore(),
        _nhtsaApiService = nhtsaApiService ?? NhtsaApiService(),
        _csvService = csvService ?? const CsvVehicleService(),
        _seedJsonLoader = seedJsonLoader ??
            (() => rootBundle.loadString('assets/data/us_vehicles_seed.json'));

  final VehicleStore _store;
  final NhtsaApiService _nhtsaApiService;
  final CsvVehicleService _csvService;
  final Future<String> Function() _seedJsonLoader;

  /// Seeds the local vehicle store with popular US vehicles if empty.
  Future<int> initializeAndSeedIfEmpty() async {
    final count = await _store.getVehicleCount();
    if (count > 0) return count;

    final rawJson = await _seedJsonLoader();
    final decoded = jsonDecode(rawJson) as List<Object?>;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final seedVehicles = decoded
        .whereType<Map<String, Object?>>()
        .map(
          (entry) => Vehicle.fromMap({
            ...entry,
            'source': VehicleDataSource.seed.code,
            'updated_at': nowIso,
          }),
        )
        .toList();

    await _store.seedIfEmpty(seedVehicles);
    return _store.getVehicleCount();
  }

  Future<int> getVehicleCount() => _store.getVehicleCount();

  Future<List<String>> getDistinctMakes() => _store.getDistinctMakes();

  Future<List<String>> getDistinctModels({String? make}) =>
      _store.getDistinctModels(make: make);

  Future<List<int>> getAvailableYears({String? make, String? model}) =>
      _store.getAvailableYears(make: make, model: model);

  Future<List<BodyStyle>> getAvailableBodyStyles({
    String? make,
    String? model,
    int? year,
  }) =>
      _store.getAvailableBodyStyles(
        make: make,
        model: model,
        year: year,
      );

  Future<List<Vehicle>> searchVehicles({
    String? query,
    String? make,
    String? model,
    int? year,
    BodyStyle? bodyStyle,
  }) {
    return _store.searchVehicles(
      query: query,
      make: make,
      model: model,
      year: year,
      bodyStyle: bodyStyle,
    );
  }

  Future<void> recordRecentVehicle(int vehicleId) =>
      _store.recordRecentVehicle(vehicleId);

  Future<List<Vehicle>> getRecentVehicles({int limit = 8}) =>
      _store.getRecentVehicles(limit: limit);

  Future<void> clearRecentVehicles() => _store.clearRecentVehicles();

  Future<Vehicle> upsertVehicle(Vehicle vehicle) =>
      _store.upsertVehicle(vehicle);

  Future<void> deleteVehicle(int id) => _store.deleteVehicle(id);

  Future<CsvImportSummary> importFromCsv(String rawCsv) async {
    final parsed = _csvService.parseCsv(rawCsv);
    if (parsed.vehicles.isEmpty) {
      return CsvImportSummary(insertedOrUpdated: 0, errors: parsed.errors);
    }

    await _store.bulkUpsert(parsed.vehicles);
    return CsvImportSummary(
      insertedOrUpdated: parsed.vehicles.length,
      errors: parsed.errors,
    );
  }

  Future<String> exportAllToCsv() async {
    final all = await searchVehicles();
    return _csvService.exportCsv(all);
  }

  Future<List<NhtsaModelResult>> searchNhtsaModels({
    required String make,
    required int year,
  }) {
    return _nhtsaApiService.fetchModelsForMakeYear(make: make, year: year);
  }

  Future<NhtsaVinResult> decodeNhtsaVin(String vin) {
    return _nhtsaApiService.decodeVin(vin);
  }

  Future<void> closeStore() => _store.close();

  void dispose() {
    _nhtsaApiService.dispose();
  }
}
