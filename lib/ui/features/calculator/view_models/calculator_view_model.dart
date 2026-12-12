import 'package:flutter/foundation.dart';
import 'package:wrap_calc_us/domain/models/quote_estimate.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';
import 'package:wrap_calc_us/domain/models/vinyl_type.dart';
import 'package:wrap_calc_us/domain/models/wrap_estimate.dart';
import 'package:wrap_calc_us/domain/models/wrap_panel.dart';
import 'package:wrap_calc_us/domain/use_cases/calculate_wrap_material.dart';
import 'package:wrap_calc_us/domain/use_cases/calculate_wrap_quote.dart';

/// ViewModel managing the active wrap calculation, vinyl cost estimator,
/// customer quote metadata, and measurement units.
class CalculatorViewModel extends ChangeNotifier {
  CalculatorViewModel({
    this._calculateWrapMaterial = const CalculateWrapMaterial(),
    this._calculateWrapQuote = const CalculateWrapQuote(),
  });

  final CalculateWrapMaterial _calculateWrapMaterial;
  final CalculateWrapQuote _calculateWrapQuote;

  Vehicle? _selectedVehicle;
  Vehicle? get selectedVehicle => _selectedVehicle;

  UnitSystem _unitSystem = UnitSystem.imperial;
  UnitSystem get unitSystem => _unitSystem;

  Set<WrapPanel> _selectedPanels = WrapPanel.fullWrap;
  Set<WrapPanel> get selectedPanels =>
      Set<WrapPanel>.unmodifiable(_selectedPanels);

  double _rollWidthIn = CalculateWrapMaterial.defaultRollWidthIn;
  double get rollWidthIn => _rollWidthIn;

  double _wastePercentage = CalculateWrapMaterial.defaultWastePercentage;
  double get wastePercentage => _wastePercentage;

  bool _includeDoorJambs = false;
  bool get includeDoorJambs => _includeDoorJambs;

  // Pricing & quote state
  VinylType _vinylType = VinylType.gloss;
  VinylType get vinylType => _vinylType;

  double _pricePerLinearFtUsd = VinylType.gloss.defaultPricePerLinearFtUsd;
  double get pricePerLinearFtUsd => _pricePerLinearFtUsd;

  double _laborCostUsd = 0.0;
  double get laborCostUsd => _laborCostUsd;

  double _suppliesCostUsd = 0.0;
  double get suppliesCostUsd => _suppliesCostUsd;

  double _taxPercentage = 0.0;
  double get taxPercentage => _taxPercentage;

  String _shopName = 'WrapCalc Studio';
  String get shopName => _shopName;

  String _customerName = '';
  String get customerName => _customerName;

  String _customerPhone = '';
  String get customerPhone => _customerPhone;

  String _quoteNotes = 'Validez del presupuesto: 15 días. Incluye limpieza y descontaminación previa.';
  String get quoteNotes => _quoteNotes;

  WrapEstimate? _estimate;
  WrapEstimate? get estimate => _estimate;

  QuoteEstimate? _quoteEstimate;
  QuoteEstimate? get quoteEstimate => _quoteEstimate;

  void selectVehicle(Vehicle vehicle) {
    _selectedVehicle = vehicle;
    _recalculate();
  }

  void setUnitSystem(UnitSystem system) {
    if (_unitSystem == system) return;
    _unitSystem = system;
    notifyListeners();
  }

  void toggleUnitSystem() {
    _unitSystem = _unitSystem == UnitSystem.imperial
        ? UnitSystem.metric
        : UnitSystem.imperial;
    notifyListeners();
  }

  void togglePanel(WrapPanel panel) {
    final next = Set<WrapPanel>.from(_selectedPanels);
    if (next.contains(panel)) {
      next.remove(panel);
    } else {
      next.add(panel);
    }
    _selectedPanels = next;
    _recalculate();
  }

  void applyPanelPreset(Set<WrapPanel> preset) {
    _selectedPanels = Set<WrapPanel>.from(preset);
    _recalculate();
  }

  void clearPanels() {
    _selectedPanels = <WrapPanel>{};
    _recalculate();
  }

  void setRollWidthIn(double inches) {
    _rollWidthIn = inches;
    _recalculate();
  }

  void setWastePercentage(double percentage) {
    _wastePercentage = percentage.clamp(0.05, 0.40);
    _recalculate();
  }

  void setIncludeDoorJambs(bool value) {
    _includeDoorJambs = value;
    _recalculate();
  }

  void setVinylType(VinylType type, {bool applyDefaults = true}) {
    _vinylType = type;
    if (applyDefaults) {
      _pricePerLinearFtUsd = type.defaultPricePerLinearFtUsd;
      _wastePercentage = type.recommendedWaste;
    }
    _recalculate();
  }

  void setPricePerLinearFtUsd(double price) {
    _pricePerLinearFtUsd = price.clamp(0.0, 10000.0);
    _recalculate();
  }

  void setLaborCostUsd(double labor) {
    _laborCostUsd = labor.clamp(0.0, 100000.0);
    _recalculate();
  }

  void applySuggestedLabor() {
    final est = _estimate;
    if (est == null) return;
    _laborCostUsd = _calculateWrapQuote.suggestLaborUsd(
      wrapEstimate: est,
      vinylType: _vinylType,
    );
    _recalculate();
  }

  void setSuppliesCostUsd(double supplies) {
    _suppliesCostUsd = supplies.clamp(0.0, 50000.0);
    _recalculate();
  }

  void setTaxPercentage(double tax) {
    _taxPercentage = tax.clamp(0.0, 0.35);
    _recalculate();
  }

  void updateQuoteMetadata({
    String? shopName,
    String? customerName,
    String? customerPhone,
    String? quoteNotes,
  }) {
    if (shopName != null) _shopName = shopName;
    if (customerName != null) _customerName = customerName;
    if (customerPhone != null) _customerPhone = customerPhone;
    if (quoteNotes != null) _quoteNotes = quoteNotes;
    _recalculate();
  }

  /// Helper to quickly compute a full-wrap linear-feet preview for catalog cards.
  WrapEstimate quickFullWrapEstimate(Vehicle vehicle) {
    return _calculateWrapMaterial(
      vehicle: vehicle,
      selectedPanels: WrapPanel.fullWrap,
      rollWidthIn: _rollWidthIn,
      wastePercentage: _wastePercentage,
    );
  }

  void _recalculate() {
    final vehicle = _selectedVehicle;
    if (vehicle == null) {
      _estimate = null;
      _quoteEstimate = null;
    } else {
      final wrap = _calculateWrapMaterial(
        vehicle: vehicle,
        selectedPanels: _selectedPanels,
        rollWidthIn: _rollWidthIn,
        wastePercentage: _wastePercentage,
        includeDoorJambs: _includeDoorJambs,
      );
      _estimate = wrap;
      _quoteEstimate = _calculateWrapQuote(
        wrapEstimate: wrap,
        vinylType: _vinylType,
        pricePerLinearFtUsd: _pricePerLinearFtUsd,
        laborCostUsd: _laborCostUsd,
        suppliesCostUsd: _suppliesCostUsd,
        taxPercentage: _taxPercentage,
        shopName: _shopName,
        customerName: _customerName,
        customerPhone: _customerPhone,
        notes: _quoteNotes,
      );
    }
    notifyListeners();
  }
}
