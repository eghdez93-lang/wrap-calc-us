import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wrap_calc_us/data/database/app_database.dart';
import 'package:wrap_calc_us/data/database/vehicle_store_io.dart';
import 'package:wrap_calc_us/data/repositories/vehicle_repository.dart';
import 'package:wrap_calc_us/data/services/nhtsa_api_service.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

void main() {
  late AppDatabase db;
  late VehicleRepository repository;

  setUp(() {
    db = AppDatabase(inMemory: true);
    final mockHttp = MockClient((request) async {
      if (request.url.path.contains('GetModelsForMakeYear')) {
        return http.Response(
          jsonEncode({
            'Results': [
              {
                'Make_ID': 448,
                'Make_Name': 'TOYOTA',
                'Model_ID': 2217,
                'Model_Name': 'RAV4',
              },
              {
                'Make_ID': 448,
                'Make_Name': 'TOYOTA',
                'Model_ID': 2469,
                'Model_Name': 'Tundra',
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.contains('DecodeVinValues')) {
        return http.Response(
          jsonEncode({
            'Results': [
              {
                'Make': 'FORD',
                'Model': 'F-150',
                'ModelYear': '2024',
                'Trim': 'Lariat',
                'BodyClass': 'Pickup',
                'WheelBaseShort': '145.4',
              },
            ],
          }),
          200,
        );
      }
      return http.Response('Not Found', 404);
    });

    repository = VehicleRepository(
      store: SqliteVehicleStore(database: db),
      nhtsaApiService: NhtsaApiService(client: mockHttp),
      seedJsonLoader: () =>
          File('assets/data/us_vehicles_seed.json').readAsString(),
    );
  });

  tearDown(() async {
    repository.dispose();
    await db.close();
  });

  test('seeds bundled US vehicle catalog into SQLite and supports search',
      () async {
    final count = await repository.initializeAndSeedIfEmpty();
    expect(count, greaterThanOrEqualTo(100));

    final makes = await repository.getDistinctMakes();
    expect(makes, containsAll(['Toyota', 'Ford', 'Tesla', 'Honda', 'BMW']));

    final pickups =
        await repository.searchVehicles(bodyStyle: BodyStyle.fullSizePickup);
    expect(pickups.any((v) => v.model == 'F-150'), isTrue);

    final queryMatches = await repository.searchVehicles(query: 'Tesla 2024');
    expect(queryMatches.any((v) => v.model == 'Model 3'), isTrue);
    expect(queryMatches.any((v) => v.model == 'Cybertruck'), isTrue);
  });

  test('supports CRUD upsert, update, delete and CSV bulk import', () async {
    await repository.initializeAndSeedIfEmpty();
    final initialCount = await repository.getVehicleCount();

    final created = await repository.upsertVehicle(
      const Vehicle(
        make: 'Lucid',
        model: 'Gravity',
        yearStart: 2025,
        yearEnd: 2026,
        bodyStyle: BodyStyle.fullSizeSuv,
        lengthIn: 198.2,
        widthIn: 78.7,
        heightIn: 65.2,
        source: VehicleDataSource.manual,
      ),
    );
    expect(created.id, isNotNull);
    expect(await repository.getVehicleCount(), initialCount + 1);

    await repository.deleteVehicle(created.id!);
    expect(await repository.getVehicleCount(), initialCount);

    final csvResult = await repository.importFromCsv('''
make,model,year_start,year_end,trim,body_style,length_in,width_in,height_in
Polestar,3,2025,2026,Long Range,midsize_suv,192.9,77.5,63.5
''');
    expect(csvResult.insertedOrUpdated, 1);
    expect(csvResult.errors, isEmpty);
    expect(
      (await repository.searchVehicles(query: 'Polestar')).length,
      1,
    );
  });

  test('queries NHTSA Make/Year models and decodes VIN cleanly', () async {
    final models =
        await repository.searchNhtsaModels(make: 'Toyota', year: 2025);
    expect(models, hasLength(2));
    expect(models.first.makeName, 'Toyota');
    expect(models.last.inferredBodyStyle, BodyStyle.fullSizePickup);

    final vin = await repository.decodeNhtsaVin('1FTFW1E84MFA00001');
    expect(vin.make, 'Ford');
    expect(vin.model, 'F-150');
    expect(vin.year, 2024);
    expect(vin.bodyStyle, BodyStyle.fullSizePickup);
    expect(vin.wheelbaseIn, 145.4);
  });

  test('supports cascading model/year filters and persisted recent queries',
      () async {
    await repository.initializeAndSeedIfEmpty();

    final toyotaModels = await repository.getDistinctModels(make: 'Toyota');
    expect(toyotaModels, containsAll(['Camry', 'RAV4', 'Tacoma']));

    final camryYears = await repository.getAvailableYears(
      make: 'Toyota',
      model: 'Camry',
    );
    expect(camryYears, contains(2025));

    final teslaStyles = await repository.getAvailableBodyStyles(make: 'Tesla');
    expect(
      teslaStyles,
      containsAll([
        BodyStyle.sedan,
        BodyStyle.compactSuv,
        BodyStyle.midsizeSuv,
        BodyStyle.fullSizePickup,
      ]),
    );
    expect(teslaStyles, isNot(contains(BodyStyle.minivan)));
    expect(teslaStyles, isNot(contains(BodyStyle.convertible)));

    final camryStyles = await repository.getAvailableBodyStyles(
      make: 'Toyota',
      model: 'Camry',
      year: 2025,
    );
    expect(camryStyles, equals([BodyStyle.sedan]));

    final matches = await repository.searchVehicles(
      make: 'Toyota',
      model: 'Camry',
      year: 2025,
      bodyStyle: BodyStyle.sedan,
    );
    expect(matches, hasLength(1));

    final camry = matches.first;
    expect(await repository.getRecentVehicles(), isEmpty);

    await repository.recordRecentVehicle(camry.id!);
    final recents = await repository.getRecentVehicles();
    expect(recents, hasLength(1));
    expect(recents.first.model, 'Camry');

    await repository.clearRecentVehicles();
    expect(await repository.getRecentVehicles(), isEmpty);
  });
}
