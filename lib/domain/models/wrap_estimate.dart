import 'vehicle.dart';
import 'wrap_panel.dart';

/// Immutable result produced by [CalculateWrapMaterial].
class WrapEstimate {
  const WrapEstimate({
    required this.vehicle,
    required this.selectedPanels,
    required this.panelNetAreasSqFt,
    required this.fullVehicleNetAreaSqFt,
    required this.selectedPanelsNetAreaSqFt,
    required this.doorJambsAreaSqFt,
    required this.netAreaSqFt,
    required this.wastePercentage,
    required this.wasteAreaSqFt,
    required this.grossAreaSqFt,
    required this.rollWidthIn,
    required this.standardRollLengthFt,
    required this.linearRollFeet,
    required this.recommendedOrderFeet,
    required this.fullRollsNeeded,
    required this.includesDoorJambs,
  });

  final Vehicle vehicle;
  final Set<WrapPanel> selectedPanels;
  final Map<WrapPanel, double> panelNetAreasSqFt;

  /// Estimated total paintable surface area if 100% of exterior panels were wrapped.
  final double fullVehicleNetAreaSqFt;

  /// Sum of net areas of only the selected exterior panels.
  final double selectedPanelsNetAreaSqFt;

  /// Additional area for door jambs/sills when [includesDoorJambs] is true.
  final double doorJambsAreaSqFt;

  /// Total net wrappable surface area (selected panels + optional door jambs).
  final double netAreaSqFt;

  /// Waste / overlap / tuck-in factor (e.g. 0.20 for 20%).
  final double wastePercentage;

  /// Extra surface area added to account for trimming, overlaps, and stretching.
  final double wasteAreaSqFt;

  /// Gross surface area to purchase (`netAreaSqFt + wasteAreaSqFt`).
  final double grossAreaSqFt;

  /// Vinyl roll width in inches (standard US roll = 60").
  final double rollWidthIn;

  /// Full commercial roll length in feet (standard 3M / Avery roll = 75 ft / 25 yds).
  final double standardRollLengthFt;

  /// Calculated linear length of vinyl roll needed (in feet).
  final double linearRollFeet;

  /// Practical linear feet to order (rounded up cleanly).
  final int recommendedOrderFeet;

  /// Equivalent count of full standard rolls (e.g. 0.85 rolls or 1.2 rolls).
  final double fullRollsNeeded;

  final bool includesDoorJambs;

  bool get isFullWrap => selectedPanels.length == WrapPanel.values.length;

  double get coverageRatio => fullVehicleNetAreaSqFt <= 0
      ? 0
      : (selectedPanelsNetAreaSqFt / fullVehicleNetAreaSqFt).clamp(0.0, 1.0);
}
