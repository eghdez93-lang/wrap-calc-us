import 'dart:convert';

import 'package:web/web.dart' as web;
import 'package:wrap_calc_us/data/database/vehicle_store.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

/// Browser `localStorage`-backed [VehicleStore] for Flutter Web.
class WebVehicleStore implements VehicleStore {
  static const String _storageKey = 'wrap_calc_us_vehicles_v1';
  static const String _recentsKey = 'wrap_calc_us_recents_v1';

  List<Vehicle>? _cache;
  List<int>? _recentIds;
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

  List<int> _ensureRecentsLoaded() {
    if (_recentIds != null) return _recentIds!;
    final raw = web.window.localStorage.getItem(_recentsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<Object?>;
        _recentIds = decoded.whereType<num>().map((e) => e.toInt()).toList();
        return _recentIds!;
      } catch (_) {}
    }
    _recentIds = <int>[];
    return _recentIds!;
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

  void _persistRecents() {
    final recents = _ensureRecentsLoaded();
    try {
      web.window.localStorage.setItem(_recentsKey, jsonEncode(recents));
    } catch (_) {}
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
  Future<List<String>> getDistinctModels({String? make}) async {
    final list = _ensureLoaded().where((v) {
      if (make != null && make.trim().isNotEmpty) {
        return v.make.toLowerCase() == make.trim().toLowerCase();
      }
      return true;
    });
    final models = list.map((v) => v.model).toSet().toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return models;
  }

  @override
  Future<List<int>> getAvailableYears({String? make, String? model}) async {
    final years = <int>{};
    for (final v in _ensureLoaded()) {
      if (make != null &&
          make.trim().isNotEmpty &&
          v.make.toLowerCase() != make.trim().toLowerCase()) {
        continue;
      }
      if (model != null &&
          model.trim().isNotEmpty &&
          v.model.toLowerCase() != model.trim().toLowerCase()) {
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
    for (final v in _ensureLoaded()) {
      if (make != null &&
          make.trim().isNotEmpty &&
          v.make.toLowerCase() != make.trim().toLowerCase()) {
        continue;
      }
      if (model != null &&
          model.trim().isNotEmpty &&
          v.model.toLowerCase() != model.trim().toLowerCase()) {
        continue;
      }
      if (year != null && (v.yearStart > year || v.yearEnd < year)) {
        continue;
      }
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
      if (model != null &&
          model.trim().isNotEmpty &&
          v.model.toLowerCase() != model.trim().toLowerCase()) {
        return false;
      }
      if (year != null && (v.yearStart > year || v.yearEnd < year)) {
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

    final recents = _ensureRecentsLoaded();
    recents.remove(id);
    _persistRecents();
  }

  @override
  Future<void> bulkUpsert(List<Vehicle> vehicles) async {
    for (final v in vehicles) {
      await upsertVehicle(v);
    }
  }

  @override
  Future<void> recordRecentVehicle(int vehicleId) async {
    final recents = _ensureRecentsLoaded();
    recents.remove(vehicleId);
    recents.insert(0, vehicleId);
    if (recents.length > 20) {
      recents.removeRange(20, recents.length);
    }
    _persistRecents();
  }

  @override
  Future<List<Vehicle>> getRecentVehicles({int limit = 8}) async {
    final list = _ensureLoaded();
    final byId = <int, Vehicle>{
      for (final v in list)
        if (v.id != null) v.id!: v,
    };
    final recents = _ensureRecentsLoaded();
    final out = <Vehicle>[];
    for (final id in recents) {
      final match = byId[id];
      if (match != null) {
        out.add(match);
        if (out.length >= limit) break;
      }
    }
    return out;
  }

  @override
  Future<void> clearRecentVehicles() async {
    _recentIds = <int>[];
    _persistRecents();
  }

  @override
  Future<void> close() async {}
}

VehicleStore createPlatformVehicleStore() => WebVehicleStore();
