import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:wrap_calc_us/data/services/pdf_saver.dart';
import 'package:wrap_calc_us/domain/models/quote_estimate.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';

/// Generates customer-ready PDF quotes and formatted WhatsApp messages
/// from a [QuoteEstimate].
class QuoteExportService {
  const QuoteExportService();

  /// Builds a clean multi-section PDF document as raw bytes.
  Future<Uint8List> buildPdfBytes({
    required QuoteEstimate quote,
    required UnitSystem unitSystem,
  }) async {
    final doc = pw.Document(
      title: 'Presupuesto Wrapping - ${quote.wrapEstimate.vehicle.displayName}',
      author: quote.shopName,
    );

    final wrap = quote.wrapEstimate;
    final vehicle = wrap.vehicle;
    final dateStr =
        '${quote.createdAt.year}-${quote.createdAt.month.toString().padLeft(2, '0')}-${quote.createdAt.day.toString().padLeft(2, '0')}';

    final recommendedLinear = unitSystem == UnitSystem.imperial
        ? '${wrap.recommendedOrderFeet} ft'
        : '${UnitSystem.feetToMeters(wrap.recommendedOrderFeet.toDouble()).toStringAsFixed(1)} m';

    final accent = PdfColor.fromHex('#FF6D00');
    final slate = PdfColor.fromHex('#1E293B');
    final muted = PdfColor.fromHex('#64748B');
    final softBg = PdfColor.fromHex('#F8FAFC');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          // Header banner
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: slate,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      quote.shopName.toUpperCase(),
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'PRESUPUESTO DE WRAPPING AUTOMOTRIZ',
                      style: pw.TextStyle(
                        color: accent,
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Fecha: $dateStr',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 10,
                      ),
                    ),
                    if (quote.customerName.isNotEmpty) ...[
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Cliente: ${quote.customerName}',
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 10,
                        ),
                      ),
                    ],
                    if (quote.customerPhone.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Tel: ${quote.customerPhone}',
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Vehicle & material specs
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: softBg,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  _pdfSafe('${vehicle.displayName} (${vehicle.yearRangeLabel})'),
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: slate,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  _pdfSafe(
                    '${vehicle.bodyStyle.label}${vehicle.trim.isNotEmpty ? ' | ${vehicle.trim}' : ''}',
                  ),
                  style: pw.TextStyle(fontSize: 10, color: muted),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Dimensiones: L ${unitSystem.formatVehicleDimension(vehicle.lengthIn)} x '
                      'A ${unitSystem.formatVehicleDimension(vehicle.widthIn)} x '
                      'H ${unitSystem.formatVehicleDimension(vehicle.heightIn)}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      'Vinilo: ${quote.vinylType.label}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Material a pedir: $recommendedLinear (rollo ${unitSystem.formatRollWidth(wrap.rollWidthIn)})',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Area neta: ${unitSystem.formatArea(wrap.netAreaSqFt)} | Bruta (+${(wrap.wastePercentage * 100).round()}%): ${unitSystem.formatArea(wrap.grossAreaSqFt)}',
                      style: pw.TextStyle(fontSize: 9, color: muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Panels breakdown table
          pw.Text(
            'Zonas incluidas (${wrap.selectedPanels.length} paneles${wrap.includesDoorJambs ? ' + marcos de puertas' : ''})',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: slate,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 10,
            ),
            headerDecoration: pw.BoxDecoration(color: slate),
            cellStyle: const pw.TextStyle(fontSize: 9.5),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            headers: const ['Panel / Zona', 'Detalle', 'Superficie neta'],
            data: [
              ...wrap.selectedPanels.map(
                (panel) => [
                  panel.label,
                  panel.subtitle,
                  unitSystem.formatArea(wrap.panelNetAreasSqFt[panel] ?? 0.0),
                ],
              ),
              if (wrap.includesDoorJambs)
                [
                  'Marcos de puertas',
                  'Door jambs / interiores (+12%)',
                  unitSystem.formatArea(wrap.doorJambsAreaSqFt),
                ],
            ],
          ),
          pw.SizedBox(height: 18),

          // Cost breakdown
          pw.Text(
            'Resumen economico (USD)',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: slate,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Column(
              children: [
                _pdfPriceRow(
                  'Material vinilo ${quote.vinylType.label} ($recommendedLinear)',
                  _formatUsd(quote.materialCostUsd),
                ),
                if (quote.laborCostUsd > 0)
                  _pdfPriceRow(
                    'Mano de obra / instalacion',
                    _formatUsd(quote.laborCostUsd),
                  ),
                if (quote.suppliesCostUsd > 0)
                  _pdfPriceRow(
                    'Insumos / preparacion',
                    _formatUsd(quote.suppliesCostUsd),
                  ),
                pw.Divider(color: PdfColors.grey300),
                _pdfPriceRow('Subtotal', _formatUsd(quote.subtotalUsd)),
                if (quote.taxPercentage > 0)
                  _pdfPriceRow(
                    'Impuestos (${(quote.taxPercentage * 100).toStringAsFixed(1)}%)',
                    _formatUsd(quote.taxAmountUsd),
                  ),
                pw.SizedBox(height: 6),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: pw.BoxDecoration(
                    color: accent,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'TOTAL ESTIMADO',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        _formatUsd(quote.totalUsd),
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (quote.notes.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              'Notas y condiciones:',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: slate,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              quote.notes,
              style: pw.TextStyle(fontSize: 9.5, color: muted),
            ),
          ],

          pw.SizedBox(height: 16),
          pw.Text(
            'Generado con WrapCalc USA | Valores estimados sujetos a inspeccion fisica del vehiculo.',
            style: pw.TextStyle(fontSize: 8.5, color: muted),
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Generates and saves (mobile/desktop) or downloads (web) the quote PDF,
  /// returning the saved file path or browser download confirmation.
  Future<String> savePdf({
    required QuoteEstimate quote,
    required UnitSystem unitSystem,
    String? customDirectoryPath,
  }) async {
    final bytes = await buildPdfBytes(quote: quote, unitSystem: unitSystem);
    final safeName = quote.wrapEstimate.vehicle.displayName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final stamp = quote.createdAt.millisecondsSinceEpoch;
    final filename = 'wrap_quote_${safeName}_$stamp.pdf';
    return savePdfBytesPlatform(
      bytes: bytes,
      filename: filename,
      customDirectoryPath: customDirectoryPath,
    );
  }

  /// Formats a clean WhatsApp-ready quote message.
  String buildWhatsAppMessage({
    required QuoteEstimate quote,
    required UnitSystem unitSystem,
  }) {
    final wrap = quote.wrapEstimate;
    final vehicle = wrap.vehicle;
    final recommendedLinear = unitSystem == UnitSystem.imperial
        ? '${wrap.recommendedOrderFeet} ft'
        : '${UnitSystem.feetToMeters(wrap.recommendedOrderFeet.toDouble()).toStringAsFixed(1)} m';

    final scopeLabel = wrap.isFullWrap
        ? 'Wrap Completo${wrap.includesDoorJambs ? ' + Marcos de puertas' : ''}'
        : 'Wrap Parcial (${wrap.selectedPanels.map((e) => e.label).join(', ')})';

    final lines = <String>[
      '*${quote.shopName} — Presupuesto de Wrapping*',
      if (quote.customerName.isNotEmpty) 'Cliente: ${quote.customerName}',
      '',
      'Vehículo: *${vehicle.displayName}* (${vehicle.yearRangeLabel})',
      'Carrocería: ${vehicle.bodyStyle.label}',
      'Alcance: $scopeLabel',
      'Vinilo: *${quote.vinylType.label}* (${quote.vinylType.subtitle})',
      'Material estimado: *$recommendedLinear* (rollo ${unitSystem.formatRollWidth(wrap.rollWidthIn)}, +${(wrap.wastePercentage * 100).round()}% desperdicio)',
      'Superficie neta / bruta: ${unitSystem.formatArea(wrap.netAreaSqFt)} / ${unitSystem.formatArea(wrap.grossAreaSqFt)}',
      '',
      '*Desglose (USD):*',
      '• Material: ${_formatUsd(quote.materialCostUsd)}',
      if (quote.laborCostUsd > 0)
        '• Mano de obra: ${_formatUsd(quote.laborCostUsd)}',
      if (quote.suppliesCostUsd > 0)
        '• Insumos / prep: ${_formatUsd(quote.suppliesCostUsd)}',
      if (quote.taxPercentage > 0)
        '• Impuestos (${(quote.taxPercentage * 100).toStringAsFixed(1)}%): ${_formatUsd(quote.taxAmountUsd)}',
      '*TOTAL ESTIMADO: ${_formatUsd(quote.totalUsd)}*',
      if (quote.notes.isNotEmpty) ...['', 'Notas: ${quote.notes}'],
    ];

    return lines.join('\n');
  }

  /// Builds a `https://wa.me/...` URI prefilled with the formatted quote text.
  Uri buildWhatsAppUri({
    required QuoteEstimate quote,
    required UnitSystem unitSystem,
  }) {
    final message = buildWhatsAppMessage(quote: quote, unitSystem: unitSystem);
    final digits = quote.customerPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final path = digits.isEmpty ? '' : '/$digits';
    return Uri.parse(
      'https://wa.me$path?text=${Uri.encodeComponent(message)}',
    );
  }

  pw.Widget _pdfPriceRow(String label, String amount) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
          pw.Text(
            amount,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _pdfSafe(String value) => value
      .replaceAll('–', '-')
      .replaceAll('—', '-')
      .replaceAll('•', '|');

  String _formatUsd(double value) => '\$${value.toStringAsFixed(2)}';
}
