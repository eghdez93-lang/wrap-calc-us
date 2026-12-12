import 'wrap_panel.dart';

/// Standardized US vehicle body styles with empirical wrapping surface factors,
/// panel area distributions, and typical US class dimensions for NHTSA fallbacks.
enum BodyStyle {
  sedan(
    code: 'sedan',
    label: 'Sedán',
    surfaceFactor: 0.76,
    defaultLengthIn: 190.0,
    defaultWidthIn: 72.5,
    defaultHeightIn: 57.0,
  ),
  hatchback(
    code: 'hatchback',
    label: 'Hatchback',
    surfaceFactor: 0.77,
    defaultLengthIn: 175.0,
    defaultWidthIn: 71.0,
    defaultHeightIn: 57.5,
  ),
  coupe(
    code: 'coupe',
    label: 'Coupé / Deportivo',
    surfaceFactor: 0.75,
    defaultLengthIn: 185.0,
    defaultWidthIn: 74.5,
    defaultHeightIn: 53.5,
  ),
  convertible(
    code: 'convertible',
    label: 'Convertible',
    surfaceFactor: 0.70,
    defaultLengthIn: 178.0,
    defaultWidthIn: 72.0,
    defaultHeightIn: 52.0,
  ),
  wagon(
    code: 'wagon',
    label: 'Station Wagon',
    surfaceFactor: 0.78,
    defaultLengthIn: 192.0,
    defaultWidthIn: 73.5,
    defaultHeightIn: 59.5,
  ),
  compactSuv(
    code: 'compact_suv',
    label: 'SUV Compacta',
    surfaceFactor: 0.75,
    defaultLengthIn: 183.0,
    defaultWidthIn: 73.0,
    defaultHeightIn: 66.0,
  ),
  midsizeSuv(
    code: 'midsize_suv',
    label: 'SUV Mediana',
    surfaceFactor: 0.76,
    defaultLengthIn: 196.0,
    defaultWidthIn: 77.5,
    defaultHeightIn: 69.5,
  ),
  fullSizeSuv(
    code: 'full_size_suv',
    label: 'SUV Grande',
    surfaceFactor: 0.77,
    defaultLengthIn: 212.0,
    defaultWidthIn: 81.0,
    defaultHeightIn: 76.0,
  ),
  midsizePickup(
    code: 'midsize_pickup',
    label: 'Pickup Mediana',
    surfaceFactor: 0.67,
    defaultLengthIn: 213.0,
    defaultWidthIn: 75.5,
    defaultHeightIn: 72.0,
  ),
  fullSizePickup(
    code: 'full_size_pickup',
    label: 'Pickup Full-Size',
    surfaceFactor: 0.67,
    defaultLengthIn: 232.0,
    defaultWidthIn: 80.5,
    defaultHeightIn: 77.5,
  ),
  minivan(
    code: 'minivan',
    label: 'Minivan',
    surfaceFactor: 0.79,
    defaultLengthIn: 204.0,
    defaultWidthIn: 79.0,
    defaultHeightIn: 69.5,
  ),
  cargoVan(
    code: 'cargo_van',
    label: 'Van Comercial',
    surfaceFactor: 0.81,
    defaultLengthIn: 235.0,
    defaultWidthIn: 81.0,
    defaultHeightIn: 99.0,
  );

  const BodyStyle({
    required this.code,
    required this.label,
    required this.surfaceFactor,
    required this.defaultLengthIn,
    required this.defaultWidthIn,
    required this.defaultHeightIn,
  });

  final String code;
  final String label;

  /// Ratio of actual paintable/wrappable exterior surface area to the
  /// 5-sided bounding box area (L*W + 2*H*(L+W)), accounting for glass,
  /// wheel wells, grilles, open pickup beds, and panel curvature.
  final double surfaceFactor;

  /// Typical US market average dimensions (inches) used as editable defaults
  /// when importing a model from NHTSA vPIC.
  final double defaultLengthIn;
  final double defaultWidthIn;
  final double defaultHeightIn;

  /// Relative share of each panel in the vehicle's total wrappable exterior area.
  /// Every map sums to 1.00.
  Map<WrapPanel, double> get panelWeights {
    return switch (this) {
      BodyStyle.sedan || BodyStyle.hatchback || BodyStyle.wagon => const {
          WrapPanel.hood: 0.125,
          WrapPanel.roof: 0.125,
          WrapPanel.trunkOrTailgate: 0.085,
          WrapPanel.frontBumper: 0.105,
          WrapPanel.rearBumper: 0.095,
          WrapPanel.doors: 0.220,
          WrapPanel.frontFenders: 0.085,
          WrapPanel.rearQuarterPanels: 0.095,
          WrapPanel.rockersAndPillars: 0.048,
          WrapPanel.sideMirrors: 0.017,
        },
      BodyStyle.coupe => const {
          WrapPanel.hood: 0.140,
          WrapPanel.roof: 0.115,
          WrapPanel.trunkOrTailgate: 0.080,
          WrapPanel.frontBumper: 0.110,
          WrapPanel.rearBumper: 0.100,
          WrapPanel.doors: 0.195,
          WrapPanel.frontFenders: 0.095,
          WrapPanel.rearQuarterPanels: 0.105,
          WrapPanel.rockersAndPillars: 0.043,
          WrapPanel.sideMirrors: 0.017,
        },
      BodyStyle.convertible => const {
          WrapPanel.hood: 0.160,
          WrapPanel.roof: 0.050,
          WrapPanel.trunkOrTailgate: 0.095,
          WrapPanel.frontBumper: 0.120,
          WrapPanel.rearBumper: 0.110,
          WrapPanel.doors: 0.205,
          WrapPanel.frontFenders: 0.100,
          WrapPanel.rearQuarterPanels: 0.100,
          WrapPanel.rockersAndPillars: 0.042,
          WrapPanel.sideMirrors: 0.018,
        },
      BodyStyle.compactSuv ||
      BodyStyle.midsizeSuv ||
      BodyStyle.fullSizeSuv =>
        const {
          WrapPanel.hood: 0.110,
          WrapPanel.roof: 0.145,
          WrapPanel.trunkOrTailgate: 0.090,
          WrapPanel.frontBumper: 0.100,
          WrapPanel.rearBumper: 0.090,
          WrapPanel.doors: 0.230,
          WrapPanel.frontFenders: 0.080,
          WrapPanel.rearQuarterPanels: 0.095,
          WrapPanel.rockersAndPillars: 0.045,
          WrapPanel.sideMirrors: 0.015,
        },
      BodyStyle.midsizePickup || BodyStyle.fullSizePickup => const {
          WrapPanel.hood: 0.120,
          WrapPanel.roof: 0.090,
          WrapPanel.trunkOrTailgate: 0.075,
          WrapPanel.frontBumper: 0.095,
          WrapPanel.rearBumper: 0.070,
          WrapPanel.doors: 0.215,
          WrapPanel.frontFenders: 0.090,
          WrapPanel.rearQuarterPanels: 0.185, // Pickup bed sides
          WrapPanel.rockersAndPillars: 0.045,
          WrapPanel.sideMirrors: 0.015,
        },
      BodyStyle.minivan => const {
          WrapPanel.hood: 0.085,
          WrapPanel.roof: 0.160,
          WrapPanel.trunkOrTailgate: 0.095,
          WrapPanel.frontBumper: 0.095,
          WrapPanel.rearBumper: 0.085,
          WrapPanel.doors: 0.250,
          WrapPanel.frontFenders: 0.070,
          WrapPanel.rearQuarterPanels: 0.105,
          WrapPanel.rockersAndPillars: 0.040,
          WrapPanel.sideMirrors: 0.015,
        },
      BodyStyle.cargoVan => const {
          WrapPanel.hood: 0.060,
          WrapPanel.roof: 0.185,
          WrapPanel.trunkOrTailgate: 0.095,
          WrapPanel.frontBumper: 0.075,
          WrapPanel.rearBumper: 0.065,
          WrapPanel.doors: 0.230,
          WrapPanel.frontFenders: 0.055,
          WrapPanel.rearQuarterPanels: 0.190,
          WrapPanel.rockersAndPillars: 0.035,
          WrapPanel.sideMirrors: 0.010,
        },
    };
  }

  static BodyStyle fromCode(String code) {
    final normalized = code.trim().toLowerCase();
    for (final style in BodyStyle.values) {
      if (style.code == normalized || style.name.toLowerCase() == normalized) {
        return style;
      }
    }
    return fromNhtsaBodyClass(code);
  }

  /// Maps NHTSA vPIC `BodyClass` or `VehicleType` strings into a [BodyStyle].
  static BodyStyle fromNhtsaBodyClass(String raw) {
    final text = raw.toLowerCase();
    if (text.contains('cargo van') || text.contains('step van')) {
      return BodyStyle.cargoVan;
    }
    if (text.contains('minivan')) {
      return BodyStyle.minivan;
    }
    if (text.contains('van')) {
      return BodyStyle.cargoVan;
    }
    if (text.contains('pickup') || text.contains('truck')) {
      if (text.contains('midsize') || text.contains('compact')) {
        return BodyStyle.midsizePickup;
      }
      return BodyStyle.fullSizePickup;
    }
    if (text.contains('suv') ||
        text.contains('sport utility') ||
        text.contains('mpv') ||
        text.contains('crossover')) {
      if (text.contains('full')) return BodyStyle.fullSizeSuv;
      if (text.contains('compact')) return BodyStyle.compactSuv;
      return BodyStyle.midsizeSuv;
    }
    if (text.contains('convertible') || text.contains('roadster')) {
      return BodyStyle.convertible;
    }
    if (text.contains('coupe')) {
      return BodyStyle.coupe;
    }
    if (text.contains('hatchback') || text.contains('liftback')) {
      return BodyStyle.hatchback;
    }
    if (text.contains('wagon')) {
      return BodyStyle.wagon;
    }
    return BodyStyle.sedan;
  }
}
