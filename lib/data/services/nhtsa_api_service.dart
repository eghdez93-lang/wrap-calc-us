import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../domain/models/body_style.dart';
import '../../domain/models/vehicle.dart';

/// Result returned when searching models for a Make + Year on US NHTSA vPIC.
class NhtsaModelResult {
  const NhtsaModelResult({
    required this.makeId,
    required this.makeName,
    required this.modelId,
    required this.modelName,
    required this.year,
    required this.inferredBodyStyle,
  });

  final int makeId;
  final String makeName;
  final int modelId;
  final String modelName;
  final int year;
  final BodyStyle inferredBodyStyle;

  /// Converts this catalog match into an editable [Vehicle] prefilled with
  /// typical US dimensions for its inferred [BodyStyle].
  Vehicle toEstimatedVehicle({BodyStyle? overrideBodyStyle}) {
    final style = overrideBodyStyle ?? inferredBodyStyle;
    return Vehicle(
      make: makeName,
      model: modelName,
      yearStart: year,
      yearEnd: year,
      bodyStyle: style,
      lengthIn: style.defaultLengthIn,
      widthIn: style.defaultWidthIn,
      heightIn: style.defaultHeightIn,
      source: VehicleDataSource.nhtsaEstimated,
      notes:
          'Importado de NHTSA vPIC ($year). Verifica o ajusta Largo/Ancho/Alto exactos.',
    );
  }
}

/// Result returned when decoding a 17-character US VIN via NHTSA vPIC.
class NhtsaVinResult {
  const NhtsaVinResult({
    required this.vin,
    required this.make,
    required this.model,
    required this.year,
    required this.trim,
    required this.bodyClassRaw,
    required this.bodyStyle,
    this.wheelbaseIn,
  });

  final String vin;
  final String make;
  final String model;
  final int year;
  final String trim;
  final String bodyClassRaw;
  final BodyStyle bodyStyle;
  final double? wheelbaseIn;

  Vehicle toEstimatedVehicle() {
    return Vehicle(
      make: make,
      model: model,
      yearStart: year,
      yearEnd: year,
      trim: trim,
      bodyStyle: bodyStyle,
      lengthIn: bodyStyle.defaultLengthIn,
      widthIn: bodyStyle.defaultWidthIn,
      heightIn: bodyStyle.defaultHeightIn,
      wheelbaseIn: wheelbaseIn,
      source: VehicleDataSource.nhtsaEstimated,
      notes:
          'Decodificado por VIN ($vin) en NHTSA vPIC${bodyClassRaw.isNotEmpty ? ' • $bodyClassRaw' : ''}.',
    );
  }
}

List<Map<String, Object?>> _parseNhtsaResultsList(String body) {
  final decoded = jsonDecode(body) as Map<String, Object?>;
  final rawList = decoded['Results'] as List<Object?>? ?? const <Object?>[];
  return rawList.whereType<Map<String, Object?>>().toList();
}

/// Client for the official free US NHTSA vPIC Vehicle API
/// (`https://vpic.nhtsa.dot.gov/api/`).
class NhtsaApiService {
  NhtsaApiService({http.Client? client}) : _client = client ?? http.Client();

  static const String _baseUrl = 'https://vpic.nhtsa.dot.gov/api/vehicles';
  static const Duration _timeout = Duration(seconds: 12);

  final http.Client _client;

  /// Searches all US-registered models for a given [make] and [year].
  Future<List<NhtsaModelResult>> fetchModelsForMakeYear({
    required String make,
    required int year,
  }) async {
    final trimmedMake = make.trim();
    if (trimmedMake.isEmpty) {
      throw ArgumentError('La marca no puede estar vacía.');
    }

    final encodedMake = Uri.encodeComponent(trimmedMake);
    final uri = Uri.parse(
      '$_baseUrl/GetModelsForMakeYear/make/$encodedMake/modelyear/$year?format=json',
    );

    final response = await _client.get(
      uri,
      headers: const {HttpHeaders.acceptHeader: 'application/json'},
    ).timeout(_timeout);

    if (response.statusCode != 200) {
      throw HttpException(
        'NHTSA API respondió con código ${response.statusCode}',
        uri: uri,
      );
    }

    final rows = await compute(_parseNhtsaResultsList, response.body);
    final seen = <String>{};
    final results = <NhtsaModelResult>[];

    for (final row in rows) {
      final makeName = (row['Make_Name'] as String?)?.trim() ?? trimmedMake;
      final modelName = (row['Model_Name'] as String?)?.trim() ?? '';
      if (modelName.isEmpty) continue;

      final key = '${makeName.toLowerCase()}|${modelName.toLowerCase()}';
      if (!seen.add(key)) continue;

      results.add(
        NhtsaModelResult(
          makeId: (row['Make_ID'] as num?)?.toInt() ?? 0,
          makeName: _titleCaseIfAllCaps(makeName),
          modelId: (row['Model_ID'] as num?)?.toInt() ?? 0,
          modelName: modelName,
          year: year,
          inferredBodyStyle: _inferBodyStyleFromModelName(modelName),
        ),
      );
    }

    results.sort((a, b) => a.modelName.compareTo(b.modelName));
    return results;
  }

  /// Decodes a 17-character US VIN to get Make, Model, Year, Trim, BodyClass,
  /// and optional wheelbase directly from NHTSA vPIC.
  Future<NhtsaVinResult> decodeVin(String vin) async {
    final cleanVin = vin.trim().toUpperCase();
    if (cleanVin.length != 17) {
      throw ArgumentError('El VIN debe tener exactamente 17 caracteres.');
    }

    final uri = Uri.parse(
      '$_baseUrl/DecodeVinValues/${Uri.encodeComponent(cleanVin)}?format=json',
    );

    final response = await _client.get(
      uri,
      headers: const {HttpHeaders.acceptHeader: 'application/json'},
    ).timeout(_timeout);

    if (response.statusCode != 200) {
      throw HttpException(
        'NHTSA VIN API respondió con código ${response.statusCode}',
        uri: uri,
      );
    }

    final rows = await compute(_parseNhtsaResultsList, response.body);
    if (rows.isEmpty) {
      throw StateError('No se encontraron datos en NHTSA para ese VIN.');
    }

    final row = rows.first;
    final make = (row['Make'] as String?)?.trim() ?? '';
    final model = (row['Model'] as String?)?.trim() ?? '';
    final yearStr = (row['ModelYear'] as String?)?.trim() ?? '';
    final year = int.tryParse(yearStr) ?? DateTime.now().year;
    final trim = (row['Trim'] as String?)?.trim() ?? '';
    final bodyClass = (row['BodyClass'] as String?)?.trim() ?? '';
    final wheelbaseRaw = (row['WheelBaseShort'] as String?)?.trim() ?? '';
    final wheelbase = double.tryParse(wheelbaseRaw);

    if (make.isEmpty || model.isEmpty) {
      final errorText = (row['ErrorText'] as String?)?.trim() ?? '';
      throw StateError(
        errorText.isNotEmpty
            ? 'VIN no reconocido: $errorText'
            : 'NHTSA no devolvió marca y modelo para ese VIN.',
      );
    }

    return NhtsaVinResult(
      vin: cleanVin,
      make: _titleCaseIfAllCaps(make),
      model: model,
      year: year,
      trim: trim,
      bodyClassRaw: bodyClass,
      bodyStyle: bodyClass.isNotEmpty
          ? BodyStyle.fromNhtsaBodyClass(bodyClass)
          : _inferBodyStyleFromModelName(model),
      wheelbaseIn: wheelbase,
    );
  }

  static String _titleCaseIfAllCaps(String input) {
    if (input.length <= 3) return input; // Preserve BMW, GMC, KIA, RAM
    final isAllUpper = input == input.toUpperCase();
    if (!isAllUpper) return input;
    return input
        .split(' ')
        .map((w) => w.isEmpty
            ? w
            : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  static BodyStyle _inferBodyStyleFromModelName(String modelName) {
    final lower = modelName.toLowerCase();
    if (lower.contains('transit') ||
        lower.contains('sprinter') ||
        lower.contains('promaster') ||
        lower.contains('express') ||
        lower.contains('savana')) {
      return BodyStyle.cargoVan;
    }
    if (lower.contains('odyssey') ||
        lower.contains('sienna') ||
        lower.contains('pacifica') ||
        lower.contains('carnival')) {
      return BodyStyle.minivan;
    }
    if (lower.contains('f-150') ||
        lower.contains('f-250') ||
        lower.contains('f-350') ||
        lower.contains('silverado') ||
        lower.contains('sierra') ||
        lower.contains('tundra') ||
        lower.contains('1500') ||
        lower.contains('2500') ||
        lower.contains('cybertruck')) {
      return BodyStyle.fullSizePickup;
    }
    if (lower.contains('tacoma') ||
        lower.contains('ranger') ||
        lower.contains('colorado') ||
        lower.contains('canyon') ||
        lower.contains('frontier') ||
        lower.contains('maverick') ||
        lower.contains('gladiator') ||
        lower.contains('ridgeline')) {
      return BodyStyle.midsizePickup;
    }
    if (lower.contains('tahoe') ||
        lower.contains('suburban') ||
        lower.contains('yukon') ||
        lower.contains('escalade') ||
        lower.contains('expedition') ||
        lower.contains('sequoia') ||
        lower.contains('wagoneer')) {
      return BodyStyle.fullSizeSuv;
    }
    if (lower.contains('convertible') ||
        lower.contains('spider') ||
        lower.contains('roadster') ||
        lower.contains('miata')) {
      return BodyStyle.convertible;
    }
    if (lower.contains('coupe') ||
        lower.contains('mustang') ||
        lower.contains('camaro') ||
        lower.contains('corvette') ||
        lower.contains('911') ||
        lower.contains('supra')) {
      return BodyStyle.coupe;
    }
    if (lower.contains('suv') ||
        lower.contains('rav4') ||
        lower.contains('cr-v') ||
        lower.contains('explorer') ||
        lower.contains('highlander') ||
        lower.contains('pilot') ||
        lower.contains('cherokee') ||
        lower.contains('wrangler') ||
        lower.contains('bronco') ||
        lower.contains('model y') ||
        lower.contains('model x') ||
        lower.contains('x3') ||
        lower.contains('x5') ||
        lower.contains('q5') ||
        lower.contains('q7')) {
      return BodyStyle.midsizeSuv;
    }
    return BodyStyle.sedan;
  }

  void dispose() {
    _client.close();
  }
}
