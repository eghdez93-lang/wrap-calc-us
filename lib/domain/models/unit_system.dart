/// Supported measurement systems for displaying dimensions and vinyl roll outputs.
enum UnitSystem {
  imperial('Imperial (in / ft)', 'ft', 'sq ft', 'in'),
  metric('Métrico (mm / m)', 'm', 'm²', 'm');

  const UnitSystem(
    this.label,
    this.linearUnit,
    this.areaUnit,
    this.dimensionShortUnit,
  );

  final String label;
  final String linearUnit;
  final String areaUnit;
  final String dimensionShortUnit;

  static const double inchesPerFoot = 12.0;
  static const double mmPerInch = 25.4;
  static const double metersPerFoot = 0.3048;
  static const double sqMetersPerSqFoot = 0.09290304;

  static double inchesToFeet(double inches) => inches / inchesPerFoot;
  static double inchesToMm(double inches) => inches * mmPerInch;
  static double mmToInches(double mm) => mm / mmPerInch;
  static double inchesToMeters(double inches) => inches * 0.0254;
  static double feetToMeters(double feet) => feet * metersPerFoot;
  static double metersToFeet(double meters) => meters / metersPerFoot;
  static double sqFtToSqM(double sqFt) => sqFt * sqMetersPerSqFoot;

  /// Formats a vehicle dimension stored in inches.
  String formatVehicleDimension(double inches) {
    return switch (this) {
      UnitSystem.imperial => '${inches.toStringAsFixed(1)}"',
      UnitSystem.metric => '${inchesToMm(inches).round()} mm',
    };
  }

  /// Formats an area stored in square feet.
  String formatArea(double sqFt) {
    return switch (this) {
      UnitSystem.imperial => '${sqFt.toStringAsFixed(1)} sq ft',
      UnitSystem.metric => '${sqFtToSqM(sqFt).toStringAsFixed(2)} m²',
    };
  }

  /// Formats linear roll length stored in feet.
  String formatRollLength(double feet, {int decimals = 1}) {
    return switch (this) {
      UnitSystem.imperial => '${feet.toStringAsFixed(decimals)} ft',
      UnitSystem.metric =>
        '${feetToMeters(feet).toStringAsFixed(decimals)} m',
    };
  }

  /// Formats vinyl roll width stored in inches.
  String formatRollWidth(double inches) {
    return switch (this) {
      UnitSystem.imperial => '${inches.toStringAsFixed(0)}"',
      UnitSystem.metric => '${inchesToMeters(inches).toStringAsFixed(2)} m',
    };
  }
}
