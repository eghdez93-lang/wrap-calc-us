import '../../domain/models/body_style.dart';
import '../../domain/models/unit_system.dart';
import '../../domain/models/vehicle.dart';

/// Result of parsing a CSV payload into [Vehicle] domain records.
class CsvParseResult {
  const CsvParseResult({
    required this.vehicles,
    required this.errors,
  });

  final List<Vehicle> vehicles;
  final List<String> errors;
}

/// Parses and exports vehicle catalogs in RFC-4180 CSV format.
///
/// Accepts either US imperial dimension columns (`length_in,width_in,height_in`)
/// or metric columns (`length_mm,width_mm,height_mm`).
class CsvVehicleService {
  const CsvVehicleService();

  static const List<String> exportHeaders = [
    'make',
    'model',
    'year_start',
    'year_end',
    'trim',
    'body_style',
    'length_in',
    'width_in',
    'height_in',
    'wheelbase_in',
    'notes',
  ];

  /// Sample CSV template shown to the user inside the import dialog.
  static const String sampleTemplate = '''
make,model,year_start,year_end,trim,body_style,length_in,width_in,height_in,wheelbase_in,notes
Ford,F-150 Raptor,2024,2026,SuperCrew,full_size_pickup,232.6,86.6,79.8,145.4,Widebody fenders
Tesla,Model Y Juniper,2025,2026,Long Range,compact_suv,188.6,75.6,63.9,113.8,Refresh
''';

  CsvParseResult parseCsv(String rawCsv) {
    final rows = _parseRows(rawCsv);
    if (rows.isEmpty) {
      return const CsvParseResult(
        vehicles: [],
        errors: ['El contenido CSV está vacío.'],
      );
    }

    final headerRow =
        rows.first.map((h) => h.trim().toLowerCase().replaceAll(' ', '_')).toList();
    final colIndex = <String, int>{
      for (var i = 0; i < headerRow.length; i++) headerRow[i]: i,
    };

    if (!colIndex.containsKey('make') || !colIndex.containsKey('model')) {
      return const CsvParseResult(
        vehicles: [],
        errors: [
          'Faltan columnas obligatorias "make" y "model" en la primera fila.',
        ],
      );
    }

    final vehicles = <Vehicle>[];
    final errors = <String>[];

    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.every((cell) => cell.trim().isEmpty)) continue;

      String cell(String key) {
        final idx = colIndex[key];
        if (idx == null || idx >= row.length) return '';
        return row[idx].trim();
      }

      final lineNo = i + 1;
      final make = cell('make');
      final model = cell('model');
      if (make.isEmpty || model.isEmpty) {
        errors.add('Fila $lineNo: "make" y "model" son obligatorios.');
        continue;
      }

      final yearStart = int.tryParse(cell('year_start')) ??
          int.tryParse(cell('year')) ??
          DateTime.now().year;
      final yearEnd = int.tryParse(cell('year_end')) ?? yearStart;
      final trim = cell('trim');
      final bodyStyleRaw = cell('body_style');
      final bodyStyle = bodyStyleRaw.isEmpty
          ? BodyStyle.sedan
          : BodyStyle.fromCode(bodyStyleRaw);

      final lengthIn = _parseDimensionIn(
        inchesRaw: cell('length_in'),
        mmRaw: cell('length_mm'),
      );
      final widthIn = _parseDimensionIn(
        inchesRaw: cell('width_in'),
        mmRaw: cell('width_mm'),
      );
      final heightIn = _parseDimensionIn(
        inchesRaw: cell('height_in'),
        mmRaw: cell('height_mm'),
      );

      if (lengthIn == null ||
          widthIn == null ||
          heightIn == null ||
          lengthIn <= 0 ||
          widthIn <= 0 ||
          heightIn <= 0) {
        errors.add(
          'Fila $lineNo ($make $model): dimensiones inválidas (usa length_in/width_in/height_in o _mm).',
        );
        continue;
      }

      final wheelbaseIn = _parseDimensionIn(
        inchesRaw: cell('wheelbase_in'),
        mmRaw: cell('wheelbase_mm'),
      );
      final notes = cell('notes');

      vehicles.add(
        Vehicle(
          make: make,
          model: model,
          yearStart: yearStart,
          yearEnd: yearEnd < yearStart ? yearStart : yearEnd,
          trim: trim,
          bodyStyle: bodyStyle,
          lengthIn: double.parse(lengthIn.toStringAsFixed(2)),
          widthIn: double.parse(widthIn.toStringAsFixed(2)),
          heightIn: double.parse(heightIn.toStringAsFixed(2)),
          wheelbaseIn: wheelbaseIn == null
              ? null
              : double.parse(wheelbaseIn.toStringAsFixed(2)),
          source: VehicleDataSource.csvImport,
          notes: notes.isEmpty ? null : notes,
        ),
      );
    }

    return CsvParseResult(vehicles: vehicles, errors: errors);
  }

  String exportCsv(List<Vehicle> vehicles) {
    final buffer = StringBuffer()..writeln(exportHeaders.join(','));
    for (final v in vehicles) {
      final fields = <String>[
        v.make,
        v.model,
        '${v.yearStart}',
        '${v.yearEnd}',
        v.trim,
        v.bodyStyle.code,
        v.lengthIn.toStringAsFixed(1),
        v.widthIn.toStringAsFixed(1),
        v.heightIn.toStringAsFixed(1),
        v.wheelbaseIn?.toStringAsFixed(1) ?? '',
        v.notes ?? '',
      ];
      buffer.writeln(fields.map(_escapeCsvField).join(','));
    }
    return buffer.toString();
  }

  double? _parseDimensionIn({
    required String inchesRaw,
    required String mmRaw,
  }) {
    if (inchesRaw.isNotEmpty) {
      return double.tryParse(inchesRaw.replaceAll(',', '.'));
    }
    if (mmRaw.isNotEmpty) {
      final mm = double.tryParse(mmRaw.replaceAll(',', '.'));
      return mm == null ? null : UnitSystem.mmToInches(mm);
    }
    return null;
  }

  String _escapeCsvField(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  /// Minimal RFC-4180 CSV parser handling quoted fields and embedded commas.
  List<List<String>> _parseRows(String input) {
    final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final rows = <List<String>>[];
    var currentRow = <String>[];
    final cellBuffer = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < normalized.length; i++) {
      final ch = normalized[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < normalized.length && normalized[i + 1] == '"') {
            cellBuffer.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          cellBuffer.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          currentRow.add(cellBuffer.toString());
          cellBuffer.clear();
        } else if (ch == '\n') {
          currentRow.add(cellBuffer.toString());
          cellBuffer.clear();
          rows.add(currentRow);
          currentRow = <String>[];
        } else {
          cellBuffer.write(ch);
        }
      }
    }

    if (cellBuffer.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(cellBuffer.toString());
      rows.add(currentRow);
    }

    return rows;
  }
}
