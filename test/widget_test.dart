import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/app.dart';
import 'package:wrap_calc_us/data/database/app_database.dart';
import 'package:wrap_calc_us/data/database/vehicle_store_io.dart';
import 'package:wrap_calc_us/data/repositories/vehicle_repository.dart';
import 'package:wrap_calc_us/data/services/nhtsa_api_service.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

/// Fast deterministic repository double hydrated from the real US seed JSON,
/// avoiding FFI isolate deadlocks inside Flutter's FakeAsync widget test zone.
class _FakeVehicleRepository extends VehicleRepository {
  _FakeVehicleRepository(this._items)
      : super(
          store: SqliteVehicleStore(database: AppDatabase(inMemory: true)),
          nhtsaApiService: NhtsaApiService(
            client: MockClient((_) async => http.Response('{"Results":[]}', 200)),
          ),
        );

  final List<Vehicle> _items;

  @override
  Future<int> initializeAndSeedIfEmpty() async => _items.length;

  @override
  Future<int> getVehicleCount() async => _items.length;

  @override
  Future<List<String>> getDistinctMakes() async {
    final makes = _items.map((v) => v.make).toSet().toList()..sort();
    return makes;
  }

  @override
  Future<List<Vehicle>> searchVehicles({
    String? query,
    String? make,
    BodyStyle? bodyStyle,
  }) async {
    return _items.where((v) {
      if (make != null &&
          make.isNotEmpty &&
          v.make.toLowerCase() != make.toLowerCase()) {
        return false;
      }
      if (bodyStyle != null && v.bodyStyle != bodyStyle) {
        return false;
      }
      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        final haystack =
            '${v.make} ${v.model} ${v.trim} ${v.yearStart} ${v.yearEnd}'
                .toLowerCase();
        return haystack.contains(q);
      }
      return true;
    }).toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  @override
  Future<Vehicle> upsertVehicle(Vehicle vehicle) async {
    final saved = vehicle.copyWith(id: vehicle.id ?? (_items.length + 1));
    _items.removeWhere((v) => v.id == saved.id);
    _items.add(saved);
    return saved;
  }
}

void main() {
  testWidgets(
      'loads US catalog, selects a vehicle into calculator, and toggles units & panels',
      (WidgetTester tester) async {
    final raw = File('assets/data/us_vehicles_seed.json').readAsStringSync();
    final decoded = jsonDecode(raw) as List<Object?>;
    var nextId = 1;
    final vehicles = decoded
        .whereType<Map<String, Object?>>()
        .map((m) => Vehicle.fromMap({...m, 'id': nextId++}))
        .toList();

    final repo = _FakeVehicleRepository(vehicles);

    await tester.pumpWidget(WrapCalcApp(repository: repo));
    await tester.pumpAndSettle();

    // Catalog loads seeded US models.
    expect(find.text('WrapCalc USA'), findsOneWidget);
    expect(find.text('Acura Integra'), findsOneWidget);

    // Tap a vehicle to jump straight into the Calculator screen.
    await tester.tap(find.text('Acura Integra'));
    await tester.pumpAndSettle();

    expect(find.text('Calculador de Wrapping'), findsOneWidget);
    expect(find.text('MATERIAL RECOMENDADO A PEDIR'), findsOneWidget);
    expect(find.textContaining('ft'), findsWidgets);

    // Toggle unit system from Imperial to Metric.
    await tester.tap(find.text('ft / in').last);
    await tester.pumpAndSettle();

    expect(find.text('m / mm'), findsWidgets);
    expect(find.textContaining('m²'), findsWidgets);

    // Quote card with vinyl selector and PDF/WhatsApp CTA is visible.
    expect(find.text('Estimador de costos por vinilo'), findsOneWidget);
    expect(find.text('Presupuesto PDF / WhatsApp'), findsOneWidget);

    final calcScrollable = find.descendant(
      of: find.byType(ListView).last,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('100% cobertura exterior'),
      250,
      scrollable: calcScrollable,
    );
    expect(find.text('100% cobertura exterior'), findsOneWidget);

    // Apply partial preset ("Capó + Techo") on CalculatorScreen's ListView.
    await tester.scrollUntilVisible(
      find.text('Capó + Techo'),
      300,
      scrollable: calcScrollable,
    );
    await tester.ensureVisible(find.text('Capó + Techo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Capó + Techo'));
    await tester.pumpAndSettle();

    // Scroll back up to blueprint and verify coverage dropped below 100%.
    await tester.scrollUntilVisible(
      find.text('Mapa de zonas a wrapear'),
      -300,
      scrollable: calcScrollable,
    );
    expect(find.text('100% cobertura exterior'), findsNothing);
    expect(find.textContaining('% cobertura exterior'), findsOneWidget);
  });
}
