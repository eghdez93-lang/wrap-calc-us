import 'dart:convert';

import 'package:web/web.dart' as web;
import 'package:wrap_calc_us/data/database/vehicle_store.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

/// Browser `localStorage`-backed [VehicleStore] for Flutter Web.
class WebVehicleStore implements VehicleStore {
  static const String _storageKey = 'wrap_calc_us_vehicles_v1';

  List<Vehicle>? _cache;
  int _nextId = 1;

  List<Vehicle> _ensureLoaded() {
    if (_cache != null) return _cache!;
    final raw = web.window.localStorage.getItem(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<Object?>;
        final list = decoded
            .whereType<Map<String, Object?>>()
            .map(Vehicle.fromMap)
            .toList();
        var maxId = 0;
        for (final v in list) {
          if ((v.id ?? 0) > maxId) maxId = v.id!;
        }
        _nextId = maxId + 1;
        _cache = list;
        return _cache!;
      } catch (_) {
        // Fallback to clean cache if storage is corrupted.
      }
    }
    _cache = <Vehicle>[];
    return _cache!;
  }

  void _persist() {
    final list = _ensureLoaded();
    final encoded = jsonEncode(
      list.map((v) => v.toMap(includeId: true)).toList(),
    );
    try {
      web.window.localStorage.setItem(_storageKey, encoded);
    } catch (_) {
      // Ignore quota errors in private browsing mode; keep in-memory cache.
    }
  }

  @override
  Future<int> getVehicleCount() async => _ensureLoaded().length;

  @override
  Future<void> seedIfEmpty(List<Vehicle> seedVehicles) async {
    final list = _ensureLoaded();
    if (list.isNotEmpty) return;
    for (final v in seedVehicles) {
      list.add(v.copyWith(id: _nextId++));
    }
    _persist();
  }

  @override
  Future<List<String>> getDistinctMakes() async {
    final makes = _ensureLoaded().map((v) => v.make).toSet().toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return makes;
  }

  @override
  Future<List<Vehicle>> searchVehicles({
    String? query,
    String? make,
    BodyStyle? bodyStyle,
  }) async {
    final list = _ensureLoaded();
    final tokens = (query ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final filtered = list.where((v) {
      if (make != null &&
          make.trim().isNotEmpty &&
          v.make.toLowerCase() != make.trim().toLowerCase()) {
        return false;
      }
      if (bodyStyle != null && v.bodyStyle != bodyStyle) {
        return false;
      }
      for (final token in tokens) {
        final lower = token.toLowerCase();
        final yearMaybe = int.tryParse(token);
        final matchesYear = yearMaybe != null &&
            yearMaybe >= 1950 &&
            yearMaybe <= 2100 &&
            v.yearStart <= yearMaybe &&
            v.yearEnd >= yearMaybe;
        final matchesText = v.make.toLowerCase().contains(lower) ||
            v.model.toLowerCase().contains(lower) ||
            v.trim.toLowerCase().contains(lower) ||
            (v.notes?.toLowerCase().contains(lower) ?? false);
        if (!matchesYear && !matchesText) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      final makeCmp = a.make.toLowerCase().compareTo(b.make.toLowerCase());
      if (makeCmp != 0) return makeCmp;
      final modelCmp = a.model.toLowerCase().compareTo(b.model.toLowerCase());
      if (modelCmp != 0) return modelCmp;
      return b.yearEnd.compareTo(a.yearEnd);
    });
    return filtered;
  }

  @override
  Future<Vehicle> upsertVehicle(Vehicle vehicle) async {
    final list = _ensureLoaded();
    final stamped = vehicle.copyWith(updatedAt: DateTime.now().toUtc());

    if (stamped.id != null) {
      final idx = list.indexWhere((v) => v.id == stamped.id);
      if (idx != -1) {
        list[idx] = stamped;
        _persist();
        return stamped;
      }
    }

    final dedupeIdx = list.indexWhere((v) => v.dedupeKey == stamped.dedupeKey);
    if (dedupeIdx != -1) {
      final updated = stamped.copyWith(id: list[dedupeIdx].id);
      list[dedupeIdx] = updated;
      _persist();
      return updated;
    }

    final created = stamped.copyWith(id: _nextId++);
    list.add(created);
    _persist();
    return created;
  }

  @override
  Future<void> deleteVehicle(int id) async {
    final list = _ensureLoaded();
    list.removeWhere((v) => v.id == id);
    _persist();
  }

  @override
  Future<void> bulkUpsert(List<Vehicle> vehicles) async {
    for (final v in vehicles) {
      await upsertVehicle(v);
    }
  }

  @override
  Future<void> close() async {}
}

VehicleStore createPlatformVehicleStore() => WebVehicleStore();
