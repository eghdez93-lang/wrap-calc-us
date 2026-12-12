import 'package:flutter/foundation.dart';
import 'package:wrap_calc_us/data/repositories/vehicle_repository.dart';
import 'package:wrap_calc_us/data/services/nhtsa_api_service.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

/// ViewModel managing the Home screen search bar, cascading 4-filter selectors
/// (Make -> Model -> Year -> Available BodyStyles), recent queries, CRUD, CSV,
/// and NHTSA API.
class CatalogViewModel extends ChangeNotifier {
  CatalogViewModel({required this._repository});

  final VehicleRepository _repository;

  List<Vehicle> _vehicles = const [];
  List<Vehicle> get vehicles => _vehicles;

  List<Vehicle> _recentVehicles = const [];
  List<Vehicle> get recentVehicles => _recentVehicles;

  List<String> _makes = const [];
  List<String> get makes => _makes;

  List<String> _models = const [];
  List<String> get models => _models;

  List<int> _years = const [];
  List<int> get years => _years;

  List<BodyStyle> _availableBodyStyles = BodyStyle.values;
  List<BodyStyle> get availableBodyStyles => _availableBodyStyles;

  int _totalCount = 0;
  int get totalCount => _totalCount;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String? _selectedMake;
  String? get selectedMake => _selectedMake;

  String? _selectedModel;
  String? get selectedModel => _selectedModel;

  int? _selectedYear;
  int? get selectedYear => _selectedYear;

  BodyStyle? _selectedBodyStyle;
  BodyStyle? get selectedBodyStyle => _selectedBodyStyle;

  bool _bodyStyleAutoSelected = false;

  /// True when the current make/model/year combination uniquely determines a
  /// single body style, so no other style options exist to switch to.
  bool get isBodyStyleLockedToSingle =>
      (_selectedMake != null ||
          _selectedModel != null ||
          _selectedYear != null) &&
      _availableBodyStyles.length == 1;

  bool get hasActiveFilter =>
      _searchQuery.trim().isNotEmpty ||
      _selectedMake != null ||
      _selectedModel != null ||
      _selectedYear != null ||
      _selectedBodyStyle != null;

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
      await _reloadAll();
    } catch (e) {
      _errorMessage = 'Error al cargar la base de datos: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadAll() async {
    _makes = await _repository.getDistinctMakes();
    _models = await _repository.getDistinctModels(make: _selectedMake);
    _years = await _repository.getAvailableYears(
      make: _selectedMake,
      model: _selectedModel,
    );
    await _syncAvailableBodyStyles();
    _totalCount = await _repository.getVehicleCount();
    _recentVehicles = await _repository.getRecentVehicles();
    _vehicles = await _repository.searchVehicles(
      query: _searchQuery,
      make: _selectedMake,
      model: _selectedModel,
      year: _selectedYear,
      bodyStyle: _selectedBodyStyle,
    );
  }

  /// Refreshes [_availableBodyStyles] based on current Make, Model, and Year.
  ///
  /// Drops invalid style selections and auto-selects when a make/model/year
  /// uniquely maps to a single style.
  Future<void> _syncAvailableBodyStyles() async {
    _availableBodyStyles = await _repository.getAvailableBodyStyles(
      make: _selectedMake,
      model: _selectedModel,
      year: _selectedYear,
    );

    final hasParentFilter = _selectedMake != null ||
        _selectedModel != null ||
        _selectedYear != null;

    if (hasParentFilter && _availableBodyStyles.length == 1) {
      _selectedBodyStyle = _availableBodyStyles.first;
      _bodyStyleAutoSelected = true;
    } else {
      if (_bodyStyleAutoSelected) {
        _selectedBodyStyle = null;
        _bodyStyleAutoSelected = false;
      } else if (_selectedBodyStyle != null &&
          !_availableBodyStyles.contains(_selectedBodyStyle)) {
        _selectedBodyStyle = null;
      }
    }
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    await _refreshFilteredList();
  }

  Future<void> setSelectedMake(String? make) async {
    final normalized = (make == null || make.isEmpty) ? null : make;
    if (_selectedMake == normalized) return;
    _selectedMake = normalized;
    _selectedModel = null;
    _models = await _repository.getDistinctModels(make: _selectedMake);
    _years = await _repository.getAvailableYears(make: _selectedMake);
    if (_selectedYear != null && !_years.contains(_selectedYear)) {
      _selectedYear = null;
    }
    await _syncAvailableBodyStyles();
    await _refreshFilteredList();
  }

  Future<void> setSelectedModel(String? model) async {
    final normalized = (model == null || model.isEmpty) ? null : model;
    if (_selectedModel == normalized) return;
    _selectedModel = normalized;
    _years = await _repository.getAvailableYears(
      make: _selectedMake,
      model: _selectedModel,
    );
    if (_selectedYear != null && !_years.contains(_selectedYear)) {
      _selectedYear = null;
    }
    await _syncAvailableBodyStyles();
    await _refreshFilteredList();
  }

  Future<void> setSelectedYear(int? year) async {
    if (_selectedYear == year) return;
    _selectedYear = year;
    await _syncAvailableBodyStyles();
    await _refreshFilteredList();
  }

  Future<void> setSelectedBodyStyle(BodyStyle? style) async {
    if (style != null && !_availableBodyStyles.contains(style)) return;
    if (_selectedBodyStyle == style) return;
    _selectedBodyStyle = style;
    _bodyStyleAutoSelected = false;
    await _refreshFilteredList();
  }

  Future<void> clearFilters() async {
    _searchQuery = '';
    _selectedMake = null;
    _selectedModel = null;
    _selectedYear = null;
    _selectedBodyStyle = null;
    _bodyStyleAutoSelected = false;
    _models = await _repository.getDistinctModels();
    _years = await _repository.getAvailableYears();
    _availableBodyStyles = await _repository.getAvailableBodyStyles();
    await _refreshFilteredList();
  }

  Future<void> _refreshFilteredList() async {
    try {
      _vehicles = await _repository.searchVehicles(
        query: _searchQuery,
        make: _selectedMake,
        model: _selectedModel,
        year: _selectedYear,
        bodyStyle: _selectedBodyStyle,
      );
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Error al filtrar vehículos: $e';
    }
    notifyListeners();
  }

  Future<void> recordRecentVehicle(Vehicle vehicle) async {
    if (vehicle.id == null) return;
    await _repository.recordRecentVehicle(vehicle.id!);
    _recentVehicles = await _repository.getRecentVehicles();
    notifyListeners();
  }

  Future<void> clearRecentVehicles() async {
    await _repository.clearRecentVehicles();
    _recentVehicles = const [];
    notifyListeners();
  }

  Future<Vehicle> saveVehicle(Vehicle vehicle) async {
    final saved = await _repository.upsertVehicle(vehicle);
    await _reloadAll();
    notifyListeners();
    return saved;
  }

  Future<void> deleteVehicle(int id) async {
    await _repository.deleteVehicle(id);
    await _reloadAll();
    notifyListeners();
  }

  Future<CsvImportSummary> importCsv(String rawCsv) async {
    final summary = await _repository.importFromCsv(rawCsv);
    await _reloadAll();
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
