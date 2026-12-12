import 'dart:math' as math;

import '../models/unit_system.dart';
import '../models/vehicle.dart';
import '../models/wrap_estimate.dart';
import '../models/wrap_panel.dart';

/// Domain use case that estimates wrappable surface area and linear vinyl roll
/// material needed for a given [Vehicle] and panel selection.
///
/// Model:
/// 1. Compute 5-sided exterior bounding box (top + 2 sides + front + rear)
///    in square feet from OEM `lengthIn`, `widthIn`, `heightIn`.
/// 2. Multiply by the vehicle's [BodyStyle.surfaceFactor] to subtract glass,
///    wheel arches, grilles, ground clearance, and open truck beds while
///    accounting for body contours and bumper wrap-around.
/// 3. Distribute the full vehicle surface across individual [WrapPanel]s using
///    body-style specific empirical proportions.
/// 4. Add optional door-jamb allowance (+12% of full exterior area) and the
///    installer's waste/overlap margin (default 20%).
/// 5. Convert gross area to linear length of a vinyl roll (default 60" / 1.52 m),
///    enforcing practical single-sheet minimum lengths on small partial jobs.
class CalculateWrapMaterial {
  const CalculateWrapMaterial();

  /// Standard vinyl roll width in the US wrap industry (60 in = 5 ft = 1.524 m).
  static const double defaultRollWidthIn = 60.0;

  /// Standard full roll length (25 yards = 75 ft = 22.86 m).
  static const double defaultStandardRollLengthFt = 75.0;

  /// Recommended default waste/overlap/tuck-in factor (20%).
  static const double defaultWastePercentage = 0.20;

  /// Door jambs & inner sills add ~12% of total exterior painted area.
  static const double doorJambsFactor = 0.12;

  WrapEstimate call({
    required Vehicle vehicle,
    required Set<WrapPanel> selectedPanels,
    double rollWidthIn = defaultRollWidthIn,
    double wastePercentage = defaultWastePercentage,
    bool includeDoorJambs = false,
    double standardRollLengthFt = defaultStandardRollLengthFt,
  }) {
    final safeRollWidthIn = rollWidthIn.clamp(24.0, 72.0);
    final safeWaste = wastePercentage.clamp(0.0, 0.50);

    final lengthFt = UnitSystem.inchesToFeet(vehicle.lengthIn);
    final widthFt = UnitSystem.inchesToFeet(vehicle.widthIn);
    final heightFt = UnitSystem.inchesToFeet(vehicle.heightIn);

    // 5-sided exterior bounding box (excluding underside).
    final topFaceSqFt = lengthFt * widthFt;
    final sideFacesSqFt = 2.0 * lengthFt * heightFt;
    final frontRearFacesSqFt = 2.0 * widthFt * heightFt;
    final boundingBoxSqFt = topFaceSqFt + sideFacesSqFt + frontRearFacesSqFt;

    final fullVehicleNetAreaSqFt =
        boundingBoxSqFt * vehicle.bodyStyle.surfaceFactor;

    final weights = vehicle.bodyStyle.panelWeights;
    final panelNetAreasSqFt = <WrapPanel, double>{
      for (final panel in WrapPanel.values)
        panel: fullVehicleNetAreaSqFt * (weights[panel] ?? 0.0),
    };

    double selectedPanelsNetAreaSqFt = 0.0;
    for (final panel in selectedPanels) {
      selectedPanelsNetAreaSqFt += panelNetAreasSqFt[panel] ?? 0.0;
    }

    final doorJambsAreaSqFt = (includeDoorJambs && selectedPanels.isNotEmpty)
        ? fullVehicleNetAreaSqFt * doorJambsFactor
        : 0.0;

    final netAreaSqFt = selectedPanelsNetAreaSqFt + doorJambsAreaSqFt;
    final wasteAreaSqFt = netAreaSqFt * safeWaste;
    final grossAreaSqFt = netAreaSqFt + wasteAreaSqFt;

    final rollWidthFt = UnitSystem.inchesToFeet(safeRollWidthIn);
    double linearRollFeet =
        grossAreaSqFt <= 0 ? 0.0 : grossAreaSqFt / rollWidthFt;

    // Practical single-sheet floor for partial wraps (e.g. a hood or roof still
    // requires a continuous cut across the vehicle's width/length plus 6" bleed).
    if (selectedPanels.isNotEmpty &&
        selectedPanels.length <= 3 &&
        !includeDoorJambs) {
      final minSheetCutFt = _estimateMinimumPartialCutFt(
        selectedPanels: selectedPanels,
        lengthFt: lengthFt,
        widthFt: widthFt,
        rollWidthFt: rollWidthFt,
      );
      linearRollFeet = math.max(linearRollFeet, minSheetCutFt);
    }

    final recommendedOrderFeet = _roundRecommendedFeet(linearRollFeet);
    final fullRollsNeeded =
        standardRollLengthFt <= 0 ? 0.0 : linearRollFeet / standardRollLengthFt;

    return WrapEstimate(
      vehicle: vehicle,
      selectedPanels: Set<WrapPanel>.unmodifiable(selectedPanels),
      panelNetAreasSqFt: Map<WrapPanel, double>.unmodifiable(panelNetAreasSqFt),
      fullVehicleNetAreaSqFt: fullVehicleNetAreaSqFt,
      selectedPanelsNetAreaSqFt: selectedPanelsNetAreaSqFt,
      doorJambsAreaSqFt: doorJambsAreaSqFt,
      netAreaSqFt: netAreaSqFt,
      wastePercentage: safeWaste,
      wasteAreaSqFt: wasteAreaSqFt,
      grossAreaSqFt: grossAreaSqFt,
      rollWidthIn: safeRollWidthIn,
      standardRollLengthFt: standardRollLengthFt,
      linearRollFeet: linearRollFeet,
      recommendedOrderFeet: recommendedOrderFeet,
      fullRollsNeeded: fullRollsNeeded,
      includesDoorJambs: includeDoorJambs,
    );
  }

  /// Ensures partial jobs (like wrapping just a hood or a roof) account for
  /// realistic roll feed length + 0.5 ft (6 in) bleed/tuck margin.
  double _estimateMinimumPartialCutFt({
    required Set<WrapPanel> selectedPanels,
    required double lengthFt,
    required double widthFt,
    required double rollWidthFt,
  }) {
    double minFeet = 0.0;
    const bleedFt = 0.5;
    for (final panel in selectedPanels) {
      switch (panel) {
        case WrapPanel.hood:
          // Typical hood spans ~28% of car length; if width > rollWidth, cut lengthwise.
          final hoodLen = lengthFt * 0.28 + bleedFt;
          minFeet += widthFt > rollWidthFt ? widthFt + bleedFt : hoodLen;
        case WrapPanel.roof:
          final roofLen = lengthFt * 0.34 + bleedFt;
          minFeet += widthFt > rollWidthFt ? widthFt + bleedFt : roofLen;
        case WrapPanel.trunkOrTailgate:
          minFeet += (widthFt * 0.85) / rollWidthFt * 2.5 + bleedFt;
        case WrapPanel.frontBumper:
        case WrapPanel.rearBumper:
          // Bumpers wrap corner-to-corner (~width + 2.5 ft wrap-around).
          minFeet += widthFt + 2.0;
        case WrapPanel.sideMirrors:
          minFeet += 1.5;
        case WrapPanel.doors:
        case WrapPanel.frontFenders:
        case WrapPanel.rearQuarterPanels:
        case WrapPanel.rockersAndPillars:
          break;
      }
    }
    return minFeet;
  }

  int _roundRecommendedFeet(double rawFeet) {
    if (rawFeet <= 0) return 0;
    if (rawFeet < 15) return rawFeet.ceil();
    // Round up to nearest even foot for medium/full wrap orders.
    final ceiled = rawFeet.ceil();
    return ceiled.isOdd ? ceiled + 1 : ceiled;
  }
}
