import 'package:wrap_calc_us/domain/models/unit_system.dart';

/// Vinyl film categories with typical US 60"-roll material pricing (USD / linear ft),
/// recommended installer waste factor, and labor complexity multiplier.
enum VinylType {
  gloss(
    code: 'gloss',
    label: 'Gloss',
    subtitle: '3M 2080 / Avery SW900 Cast Brillo',
    defaultPricePerLinearFtUsd: 12.50,
    recommendedWaste: 0.20,
    laborMultiplier: 1.0,
  ),
  matte(
    code: 'matte',
    label: 'Matte',
    subtitle: 'Cast Mate / Flat',
    defaultPricePerLinearFtUsd: 13.50,
    recommendedWaste: 0.20,
    laborMultiplier: 1.05,
  ),
  satin(
    code: 'satin',
    label: 'Satin',
    subtitle: 'Satinado / Metallic / Pearl',
    defaultPricePerLinearFtUsd: 14.50,
    recommendedWaste: 0.20,
    laborMultiplier: 1.08,
  ),
  colorShift(
    code: 'color_shift',
    label: 'Color-Shift',
    subtitle: 'Direccional / Flip (requiere misma orientación)',
    defaultPricePerLinearFtUsd: 19.50,
    recommendedWaste: 0.25,
    laborMultiplier: 1.25,
  ),
  chrome(
    code: 'chrome',
    label: 'Chrome',
    subtitle: 'Espejo / Alta complejidad de instalación',
    defaultPricePerLinearFtUsd: 32.00,
    recommendedWaste: 0.30,
    laborMultiplier: 1.65,
  ),
  ppf(
    code: 'ppf',
    label: 'PPF',
    subtitle: 'Paint Protection Film 8 mil autorregenerativo',
    defaultPricePerLinearFtUsd: 28.00,
    recommendedWaste: 0.25,
    laborMultiplier: 1.50,
  );

  const VinylType({
    required this.code,
    required this.label,
    required this.subtitle,
    required this.defaultPricePerLinearFtUsd,
    required this.recommendedWaste,
    required this.laborMultiplier,
  });

  final String code;
  final String label;
  final String subtitle;

  /// Typical wholesale/shop cost per linear foot of a 60" roll in USD.
  final double defaultPricePerLinearFtUsd;

  /// Suggested waste/overlap ratio for this film's workability.
  final double recommendedWaste;

  /// Relative installation difficulty multiplier for labor suggestions.
  final double laborMultiplier;

  /// Equivalent default price per linear meter in USD.
  double get defaultPricePerLinearMeterUsd =>
      defaultPricePerLinearFtUsd / UnitSystem.metersPerFoot;
}
