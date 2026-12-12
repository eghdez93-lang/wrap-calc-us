import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

import 'vehicle_store_io.dart'
    if (dart.library.js_interop) 'vehicle_store_web.dart' as platform;

/// Cross-platform persistence abstraction for US vehicle records and
/// recent user queries.
///
/// Uses local SQLite on Android, iOS, and desktop, and browser `localStorage`
/// when running on Flutter Web.
abstract class VehicleStore {
  Future<int> getVehicleCount();
  Future<void> seedIfEmpty(List<Vehicle> seedVehicles);
  Future<List<String>> getDistinctMakes();
  Future<List<String>> getDistinctModels({String? make});
  Future<List<int>> getAvailableYears({String? make, String? model});
  Future<List<BodyStyle>> getAvailableBodyStyles({
    String? make,
    String? model,
    int? year,
  });
  Future<List<Vehicle>> searchVehicles({
    String? query,
    String? make,
    String? model,
    int? year,
    BodyStyle? bodyStyle,
  });
  Future<Vehicle> upsertVehicle(Vehicle vehicle);
  Future<void> deleteVehicle(int id);
  Future<void> bulkUpsert(List<Vehicle> vehicles);
  Future<void> recordRecentVehicle(int vehicleId);
  Future<List<Vehicle>> getRecentVehicles({int limit = 8});
  Future<void> clearRecentVehicles();
  Future<void> close();
}

VehicleStore createDefaultVehicleStore() => platform.createPlatformVehicleStore();
