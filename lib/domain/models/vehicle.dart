import 'body_style.dart';

/// Origin of a vehicle dimension record stored in the local database.
enum VehicleDataSource {
  seed('seed', 'Catálogo USA'),
  nhtsaEstimated('nhtsa_estimated', 'NHTSA (estimado)'),
  manual('manual', 'Manual'),
  csvImport('csv_import', 'Importado CSV');

  const VehicleDataSource(this.code, this.label);

  final String code;
  final String label;

  static VehicleDataSource fromCode(String? code) {
    if (code == null) return VehicleDataSource.manual;
    return VehicleDataSource.values.firstWhere(
      (s) => s.code == code,
      orElse: () => VehicleDataSource.manual,
    );
  }
}

/// Immutable domain model representing a US-market vehicle and its exterior dimensions.
///
/// Dimensions are stored canonically in US inches (`lengthIn`, `widthIn`, `heightIn`)
/// matching OEM US spec sheets, and converted dynamically when metric units are selected.
class Vehicle {
  const Vehicle({
    this.id,
    required this.make,
    required this.model,
    required this.yearStart,
    required this.yearEnd,
    this.trim = '',
    required this.bodyStyle,
    required this.lengthIn,
    required this.widthIn,
    required this.heightIn,
    this.wheelbaseIn,
    this.source = VehicleDataSource.seed,
    this.notes,
    this.updatedAt,
  });

  final int? id;
  final String make;
  final String model;
  final int yearStart;
  final int yearEnd;
  final String trim;
  final BodyStyle bodyStyle;
  final double lengthIn;
  final double widthIn;
  final double heightIn;
  final double? wheelbaseIn;
  final VehicleDataSource source;
  final String? notes;
  final DateTime? updatedAt;

  String get displayName => '$make $model';

  String get yearRangeLabel =>
      yearStart == yearEnd ? '$yearStart' : '$yearStart–$yearEnd';

  String get subtitle {
    final parts = <String>[yearRangeLabel, bodyStyle.label];
    if (trim.trim().isNotEmpty) {
      parts.add(trim.trim());
    }
    return parts.join(' • ');
  }

  /// Normalized uniqueness key used to avoid duplicate rows during seeding/imports.
  String get dedupeKey =>
      '${make.trim().toLowerCase()}|${model.trim().toLowerCase()}|$yearStart|$yearEnd|${trim.trim().toLowerCase()}';

  Vehicle copyWith({
    int? id,
    String? make,
    String? model,
    int? yearStart,
    int? yearEnd,
    String? trim,
    BodyStyle? bodyStyle,
    double? lengthIn,
    double? widthIn,
    double? heightIn,
    double? wheelbaseIn,
    VehicleDataSource? source,
    String? notes,
    DateTime? updatedAt,
  }) {
    return Vehicle(
      id: id ?? this.id,
      make: make ?? this.make,
      model: model ?? this.model,
      yearStart: yearStart ?? this.yearStart,
      yearEnd: yearEnd ?? this.yearEnd,
      trim: trim ?? this.trim,
      bodyStyle: bodyStyle ?? this.bodyStyle,
      lengthIn: lengthIn ?? this.lengthIn,
      widthIn: widthIn ?? this.widthIn,
      heightIn: heightIn ?? this.heightIn,
      wheelbaseIn: wheelbaseIn ?? this.wheelbaseIn,
      source: source ?? this.source,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Vehicle.fromMap(Map<String, Object?> map) {
    return Vehicle(
      id: map['id'] as int?,
      make: (map['make'] as String).trim(),
      model: (map['model'] as String).trim(),
      yearStart: (map['year_start'] as num).toInt(),
      yearEnd: (map['year_end'] as num).toInt(),
      trim: (map['trim'] as String?) ?? '',
      bodyStyle: BodyStyle.fromCode(map['body_style'] as String),
      lengthIn: (map['length_in'] as num).toDouble(),
      widthIn: (map['width_in'] as num).toDouble(),
      heightIn: (map['height_in'] as num).toDouble(),
      wheelbaseIn: (map['wheelbase_in'] as num?)?.toDouble(),
      source: VehicleDataSource.fromCode(map['source'] as String?),
      notes: map['notes'] as String?,
      updatedAt: map['updated_at'] is String
          ? DateTime.tryParse(map['updated_at'] as String)
          : null,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return <String, Object?>{
      if (includeId && id != null) 'id': id,
      'make': make.trim(),
      'model': model.trim(),
      'year_start': yearStart,
      'year_end': yearEnd,
      'trim': trim.trim(),
      'body_style': bodyStyle.code,
      'length_in': lengthIn,
      'width_in': widthIn,
      'height_in': heightIn,
      'wheelbase_in': wheelbaseIn,
      'source': source.code,
      'notes': notes,
      'updated_at': (updatedAt ?? DateTime.now().toUtc()).toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Vehicle &&
        other.id == id &&
        other.make == make &&
        other.model == model &&
        other.yearStart == yearStart &&
        other.yearEnd == yearEnd &&
        other.trim == trim &&
        other.bodyStyle == bodyStyle &&
        other.lengthIn == lengthIn &&
        other.widthIn == widthIn &&
        other.heightIn == heightIn &&
        other.wheelbaseIn == wheelbaseIn &&
        other.source == source &&
        other.notes == notes;
  }

  @override
  int get hashCode => Object.hash(
        id,
        make,
        model,
        yearStart,
        yearEnd,
        trim,
        bodyStyle,
        lengthIn,
        widthIn,
        heightIn,
        wheelbaseIn,
        source,
        notes,
      );
}
