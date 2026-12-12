import 'package:flutter/foundation.dart';
import 'package:wrap_calc_us/data/repositories/vehicle_repository.dart';
import 'package:wrap_calc_us/data/services/nhtsa_api_service.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

/// ViewModel managing the local US vehicle catalog, search/filters, CRUD,
/// CSV bulk import/export, and live NHTSA vPIC API queries.
class CatalogViewModel extends ChangeNotifier {
  CatalogViewModel({required this._repository});

  final VehicleRepository _repository;

  List<Vehicle> _vehicles = const [];
  List<Vehicle> get vehicles => _vehicles;

  List<String> _makes = const [];
  List<String> get makes => _makes;

  int _totalCount = 0;
  int get totalCount => _totalCount;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String? _selectedMake;
  String? get selectedMake => _selectedMake;

  BodyStyle? _selectedBodyStyle;
  BodyStyle? get selectedBodyStyle => _selectedBodyStyle;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // Live NHTSA state
  bool _isSearchingNhtsa = false;
  bool get isSearchingNhtsa => _isSearchingNhtsa;

  List<NhtsaModelResult> _nhtsaResults = const [];
  List<NhtsaModelResult> get nhtsaResults => _nhtsaResults;

  NhtsaVinResult? _nhtsaVinResult;
  NhtsaVinResult? get nhtsaVinResult => _nhtsaVinResult;

  String? _nhtsaError;
  String? get nhtsaError => _nhtsaError;

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.initializeAndSeedIfEmpty();
      await _reloadCatalog();
    } catch (e) {
      _errorMessage = 'Error al cargar la base de datos: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadCatalog() async {
    _vehicles = await _repository.searchVehicles(
      query: _searchQuery,
      make: _selectedMake,
      bodyStyle: _selectedBodyStyle,
    );
    _makes = await _repository.getDistinctMakes();
    _totalCount = await _repository.getVehicleCount();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    await _refreshFilteredList();
  }

  Future<void> setSelectedMake(String? make) async {
    _selectedMake = (make == null || make.isEmpty) ? null : make;
    await _refreshFilteredList();
  }

  Future<void> setSelectedBodyStyle(BodyStyle? style) async {
    _selectedBodyStyle = style;
    await _refreshFilteredList();
  }

  Future<void> clearFilters() async {
    _searchQuery = '';
    _selectedMake = null;
    _selectedBodyStyle = null;
    await _refreshFilteredList();
  }

  Future<void> _refreshFilteredList() async {
    try {
      _vehicles = await _repository.searchVehicles(
        query: _searchQuery,
        make: _selectedMake,
        bodyStyle: _selectedBodyStyle,
      );
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Error al filtrar vehículos: $e';
    }
    notifyListeners();
  }

  Future<Vehicle> saveVehicle(Vehicle vehicle) async {
    final saved = await _repository.upsertVehicle(vehicle);
    await _reloadCatalog();
    notifyListeners();
    return saved;
  }

  Future<void> deleteVehicle(int id) async {
    await _repository.deleteVehicle(id);
    await _reloadCatalog();
    notifyListeners();
  }

  Future<CsvImportSummary> importCsv(String rawCsv) async {
    final summary = await _repository.importFromCsv(rawCsv);
    await _reloadCatalog();
    notifyListeners();
    return summary;
  }

  Future<String> exportCsv() {
    return _repository.exportAllToCsv();
  }

  Future<void> searchNhtsaMakeYear({
    required String make,
    required int year,
  }) async {
    _isSearchingNhtsa = true;
    _nhtsaError = null;
    _nhtsaResults = const [];
    notifyListeners();

    try {
      _nhtsaResults = await _repository.searchNhtsaModels(
        make: make,
        year: year,
      );
      if (_nhtsaResults.isEmpty) {
        _nhtsaError = 'No se encontraron modelos en NHTSA para $make ($year).';
      }
    } catch (e) {
      _nhtsaError = 'No se pudo consultar NHTSA: $e';
    } finally {
      _isSearchingNhtsa = false;
      notifyListeners();
    }
  }

  Future<void> decodeNhtsaVin(String vin) async {
    _isSearchingNhtsa = true;
    _nhtsaError = null;
    _nhtsaVinResult = null;
    notifyListeners();

    try {
      _nhtsaVinResult = await _repository.decodeNhtsaVin(vin);
    } catch (e) {
      _nhtsaError = 'Error al decodificar VIN: $e';
    } finally {
      _isSearchingNhtsa = false;
      notifyListeners();
    }
  }

  void clearNhtsaState() {
    _nhtsaResults = const [];
    _nhtsaVinResult = null;
    _nhtsaError = null;
    notifyListeners();
  }
}
