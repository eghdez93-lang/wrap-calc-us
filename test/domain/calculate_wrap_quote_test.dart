import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wrap_calc_us/data/services/quote_export_service.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';
import 'package:wrap_calc_us/domain/models/vinyl_type.dart';
import 'package:wrap_calc_us/domain/models/wrap_panel.dart';
import 'package:wrap_calc_us/domain/use_cases/calculate_wrap_material.dart';
import 'package:wrap_calc_us/domain/use_cases/calculate_wrap_quote.dart';

void main() {
  const wrapCalc = CalculateWrapMaterial();
  const quoteCalc = CalculateWrapQuote();
  const exportService = QuoteExportService();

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

  test('computes material, labor, supplies, tax, and total accurately', () {
    final wrap = wrapCalc(
      vehicle: camry,
      selectedPanels: WrapPanel.fullWrap,
    );

    final quote = quoteCalc(
      wrapEstimate: wrap,
      vinylType: VinylType.satin,
      pricePerLinearFtUsd: 15.0,
      laborCostUsd: 1800.0,
      suppliesCostUsd: 120.0,
      taxPercentage: 0.07,
      shopName: 'Apex Wraps Miami',
      customerName: 'Carlos Perez',
      customerPhone: '+1 (305) 555-0199',
    );

    final expectedMaterial = wrap.recommendedOrderFeet * 15.0;
    final expectedSubtotal = expectedMaterial + 1800.0 + 120.0;
    final expectedTax = double.parse((expectedSubtotal * 0.07).toStringAsFixed(2));
    final expectedTotal = double.parse((expectedSubtotal + expectedTax).toStringAsFixed(2));

    expect(quote.materialCostUsd, closeTo(expectedMaterial, 0.01));
    expect(quote.subtotalUsd, closeTo(expectedSubtotal, 0.01));
    expect(quote.taxAmountUsd, closeTo(expectedTax, 0.01));
    expect(quote.totalUsd, closeTo(expectedTotal, 0.01));
  });

  test('chrome and PPF suggest higher labor than standard gloss', () {
    final wrap = wrapCalc(vehicle: camry, selectedPanels: WrapPanel.fullWrap);
    final glossLabor =
        quoteCalc.suggestLaborUsd(wrapEstimate: wrap, vinylType: VinylType.gloss);
    final chromeLabor =
        quoteCalc.suggestLaborUsd(wrapEstimate: wrap, vinylType: VinylType.chrome);
    final ppfLabor =
        quoteCalc.suggestLaborUsd(wrapEstimate: wrap, vinylType: VinylType.ppf);

    expect(glossLabor, greaterThan(1000.0));
    expect(chromeLabor, greaterThan(glossLabor));
    expect(ppfLabor, greaterThan(glossLabor));
  });

  test('generates valid PDF bytes and WhatsApp URI', () async {
    final wrap = wrapCalc(vehicle: camry, selectedPanels: WrapPanel.frontEnd);
    final quote = quoteCalc(
      wrapEstimate: wrap,
      vinylType: VinylType.ppf,
      laborCostUsd: 650.0,
      customerName: 'Ana Gomez',
      customerPhone: '+1 305-555-0144',
    );

    final pdfBytes = await exportService.buildPdfBytes(
      quote: quote,
      unitSystem: UnitSystem.imperial,
    );
    expect(pdfBytes.length, greaterThan(1000));
    // PDF files start with "%PDF"
    expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');

    final tempDir = await Directory.systemTemp.createTemp('wrap_quote_test_');
    try {
      final savedPath = await exportService.savePdf(
        quote: quote,
        unitSystem: UnitSystem.metric,
        customDirectoryPath: tempDir.path,
      );
      final savedFile = File(savedPath);
      expect(savedFile.existsSync(), isTrue);
      expect(savedFile.lengthSync(), greaterThan(1000));
    } finally {
      tempDir.deleteSync(recursive: true);
    }

    final waText = exportService.buildWhatsAppMessage(
      quote: quote,
      unitSystem: UnitSystem.imperial,
    );
    expect(waText, contains('Toyota Camry'));
    expect(waText, contains('PPF'));
    expect(waText, contains('TOTAL ESTIMADO'));

    final waUri = exportService.buildWhatsAppUri(
      quote: quote,
      unitSystem: UnitSystem.imperial,
    );
    expect(waUri.scheme, 'https');
    expect(waUri.host, 'wa.me');
    expect(waUri.path, '/13055550144');
    expect(waUri.queryParameters['text'], contains('Toyota Camry'));
  });
}
