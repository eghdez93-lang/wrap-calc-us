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
  final List<int> _recentIds = <int>[];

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
  Future<List<String>> getDistinctModels({String? make}) async {
    final filtered = make == null
        ? _items
        : _items.where((v) => v.make.toLowerCase() == make.toLowerCase());
    final models = filtered.map((v) => v.model).toSet().toList()..sort();
    return models;
  }

  @override
  Future<List<int>> getAvailableYears({String? make, String? model}) async {
    final years = <int>{};
    for (final v in _items) {
      if (make != null && v.make.toLowerCase() != make.toLowerCase()) continue;
      if (model != null && v.model.toLowerCase() != model.toLowerCase()) {
        continue;
      }
      for (var y = v.yearStart; y <= v.yearEnd; y++) {
        years.add(y);
      }
    }
    return years.toList()..sort((a, b) => b.compareTo(a));
  }

  @override
  Future<List<BodyStyle>> getAvailableBodyStyles({
    String? make,
    String? model,
    int? year,
  }) async {
    final styles = <BodyStyle>{};
    for (final v in _items) {
      if (make != null && v.make.toLowerCase() != make.toLowerCase()) continue;
      if (model != null && v.model.toLowerCase() != model.toLowerCase()) {
        continue;
      }
      if (year != null && (v.yearStart > year || v.yearEnd < year)) continue;
      styles.add(v.bodyStyle);
    }
    return styles.toList()..sort((a, b) => a.index.compareTo(b.index));
  }

  @override
  Future<List<Vehicle>> searchVehicles({
    String? query,
    String? make,
    String? model,
    int? year,
    BodyStyle? bodyStyle,
  }) async {
    return _items.where((v) {
      if (make != null &&
          make.isNotEmpty &&
          v.make.toLowerCase() != make.toLowerCase()) {
        return false;
      }
      if (model != null &&
          model.isNotEmpty &&
          v.model.toLowerCase() != model.toLowerCase()) {
        return false;
      }
      if (year != null && (v.yearStart > year || v.yearEnd < year)) {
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
  Future<void> recordRecentVehicle(int vehicleId) async {
    _recentIds.remove(vehicleId);
    _recentIds.insert(0, vehicleId);
  }

  @override
  Future<List<Vehicle>> getRecentVehicles({int limit = 8}) async {
    return _recentIds
        .take(limit)
        .map((id) => _items.firstWhere((v) => v.id == id))
        .toList();
  }

  @override
  Future<void> clearRecentVehicles() async {
    _recentIds.clear();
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
      'clean Home shows filters & recent queries, searches a vehicle, saves recent, and calculates wrap',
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

    // Clean Home shows greeting, search bar, 4 filters, and empty recents with quick starters.
    expect(find.text('WrapCalc USA'), findsOneWidget);
    expect(find.text('¿Qué auto vas a wrapear?'), findsOneWidget);
    expect(find.text('Marca'), findsOneWidget);
    expect(find.text('Modelo'), findsOneWidget);
    expect(find.text('Año'), findsOneWidget);
    expect(find.text('Estilo'), findsOneWidget);
    expect(find.text('Consultas recientes'), findsOneWidget);
    expect(find.text('Aún no hay consultas recientes'), findsOneWidget);

    // Selecting Marca "Tesla" restricts Estilo strictly to Tesla's body styles.
    await tester.tap(find.text('Marca'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Tesla');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tesla').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Estilo'));
    await tester.pumpAndSettle();
    expect(find.text('Sedán'), findsWidgets);
    expect(find.text('Minivan'), findsNothing);
    expect(find.text('Convertible'), findsNothing);
    // Close picker and reset filters.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();

    // Tap quick-starter chip "Camry" and select Toyota Camry.
    await tester.ensureVisible(find.text('Camry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camry'));
    await tester.pumpAndSettle();

    expect(find.text('Toyota Camry'), findsOneWidget);
    await tester.tap(find.text('Toyota Camry'));
    await tester.pumpAndSettle();

    // Navigates straight into Calculator screen with hero card & interactive blueprint.
    expect(find.text('Calculador de Wrapping'), findsOneWidget);
    expect(find.text('MATERIAL RECOMENDADO A PEDIR'), findsOneWidget);
    expect(find.text('Mapa de zonas a wrapear'), findsOneWidget);
    expect(find.text('100% cobertura exterior'), findsOneWidget);

    // Toggle unit system from Imperial to Metric.
    await tester.tap(find.text('ft / in').last);
    await tester.pumpAndSettle();

    expect(find.text('m / mm'), findsWidgets);
    expect(find.textContaining('m²'), findsWidgets);

    // Scroll down to verify quote estimator card is present.
    final calcScrollable = find
        .descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Estimador de costos por vinilo'),
      300,
      scrollable: calcScrollable,
    );
    expect(find.text('Estimador de costos por vinilo'), findsOneWidget);

    // Return to Inicio tab, clear search, and verify Toyota Camry appears in Consultas recientes.
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();

    expect(find.text('Consultas recientes'), findsOneWidget);
    expect(find.text('Toyota Camry'), findsOneWidget);
  });
}
