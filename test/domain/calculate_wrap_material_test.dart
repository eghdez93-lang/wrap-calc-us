import 'package:flutter_test/flutter_test.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';
import 'package:wrap_calc_us/domain/models/wrap_panel.dart';
import 'package:wrap_calc_us/domain/use_cases/calculate_wrap_material.dart';

void main() {
  const calculator = CalculateWrapMaterial();

  group('BodyStyle invariants', () {
    test('every BodyStyle panelWeights map covers all panels and sums to 1.0',
        () {
      for (final style in BodyStyle.values) {
        final weights = style.panelWeights;
        expect(weights.keys.toSet(), equals(WrapPanel.values.toSet()));
        final sum = weights.values.fold<double>(0.0, (a, b) => a + b);
        expect(sum, closeTo(1.0, 0.001), reason: 'Style ${style.code}');
      }
    });
  });

  group('CalculateWrapMaterial industry accuracy', () {
    test('midsize sedan (Toyota Camry) requires ~52-60 linear ft on 60" roll',
        () {
      const camry = Vehicle(
        make: 'Toyota',
        model: 'Camry',
        yearStart: 2024,
        yearEnd: 2026,
        bodyStyle: BodyStyle.sedan,
        lengthIn: 192.1,
        widthIn: 72.4,
        heightIn: 56.9,
      );

      final estimate = calculator(
        vehicle: camry,
        selectedPanels: WrapPanel.fullWrap,
      );

      expect(estimate.isFullWrap, isTrue);
      expect(estimate.linearRollFeet, inInclusiveRange(52.0, 60.0));
      expect(estimate.recommendedOrderFeet, inInclusiveRange(54, 62));
      expect(estimate.fullRollsNeeded, lessThan(1.0));
    });

    test('full-size pickup (Ford F-150) requires ~68-80 linear ft on 60" roll',
        () {
      const f150 = Vehicle(
        make: 'Ford',
        model: 'F-150',
        yearStart: 2021,
        yearEnd: 2026,
        bodyStyle: BodyStyle.fullSizePickup,
        lengthIn: 231.7,
        widthIn: 79.9,
        heightIn: 77.2,
      );

      final estimate = calculator(
        vehicle: f150,
        selectedPanels: WrapPanel.fullWrap,
      );

      expect(estimate.linearRollFeet, inInclusiveRange(68.0, 80.0));
    });

    test('high-roof cargo van (Ford Transit 250) exceeds 1 full 75ft roll', () {
      const transit = Vehicle(
        make: 'Ford',
        model: 'Transit 250',
        yearStart: 2020,
        yearEnd: 2026,
        bodyStyle: BodyStyle.cargoVan,
        lengthIn: 235.5,
        widthIn: 81.3,
        heightIn: 108.6,
      );

      final estimate = calculator(
        vehicle: transit,
        selectedPanels: WrapPanel.fullWrap,
      );

      expect(estimate.linearRollFeet, greaterThan(95.0));
      expect(estimate.fullRollsNeeded, greaterThan(1.0));
    });

    test('partial wrap (hood only) returns realistic sheet length & < full wrap',
        () {
      const modelY = Vehicle(
        make: 'Tesla',
        model: 'Model Y',
        yearStart: 2020,
        yearEnd: 2026,
        bodyStyle: BodyStyle.compactSuv,
        lengthIn: 187.0,
        widthIn: 75.6,
        heightIn: 63.9,
      );

      final full = calculator(
        vehicle: modelY,
        selectedPanels: WrapPanel.fullWrap,
      );
      final hoodOnly = calculator(
        vehicle: modelY,
        selectedPanels: const {WrapPanel.hood},
      );

      expect(hoodOnly.isFullWrap, isFalse);
      expect(hoodOnly.linearRollFeet, greaterThanOrEqualTo(6.0));
      expect(hoodOnly.linearRollFeet, lessThan(full.linearRollFeet * 0.25));
    });

    test('door jambs toggle adds 12% exterior net area and increases roll feet',
        () {
      const civic = Vehicle(
        make: 'Honda',
        model: 'Civic',
        yearStart: 2022,
        yearEnd: 2026,
        bodyStyle: BodyStyle.sedan,
        lengthIn: 184.0,
        widthIn: 70.9,
        heightIn: 55.7,
      );

      final withoutJambs = calculator(
        vehicle: civic,
        selectedPanels: WrapPanel.fullWrap,
        includeDoorJambs: false,
      );
      final withJambs = calculator(
        vehicle: civic,
        selectedPanels: WrapPanel.fullWrap,
        includeDoorJambs: true,
      );

      expect(withJambs.doorJambsAreaSqFt,
          closeTo(withoutJambs.fullVehicleNetAreaSqFt * 0.12, 0.01));
      expect(withJambs.linearRollFeet, greaterThan(withoutJambs.linearRollFeet));
    });

    test('narrower roll width (48") requires more linear feet than 60" roll',
        () {
      const rav4 = Vehicle(
        make: 'Toyota',
        model: 'RAV4',
        yearStart: 2019,
        yearEnd: 2026,
        bodyStyle: BodyStyle.compactSuv,
        lengthIn: 180.9,
        widthIn: 73.0,
        heightIn: 67.0,
      );

      final roll60 = calculator(
        vehicle: rav4,
        selectedPanels: WrapPanel.fullWrap,
        rollWidthIn: 60.0,
      );
      final roll48 = calculator(
        vehicle: rav4,
        selectedPanels: WrapPanel.fullWrap,
        rollWidthIn: 48.0,
      );

      expect(roll48.linearRollFeet, closeTo(roll60.linearRollFeet * 1.25, 0.1));
    });
  });

  group('UnitSystem conversions', () {
    test('converts inches/mm and sq ft/m2 accurately', () {
      expect(UnitSystem.inchesToMm(60.0), closeTo(1524.0, 0.01));
      expect(UnitSystem.mmToInches(1524.0), closeTo(60.0, 0.01));
      expect(UnitSystem.sqFtToSqM(100.0), closeTo(9.29, 0.01));
      expect(UnitSystem.imperial.formatRollWidth(60.0), '60"');
      expect(UnitSystem.metric.formatRollWidth(60.0), '1.52 m');
    });
  });
}
