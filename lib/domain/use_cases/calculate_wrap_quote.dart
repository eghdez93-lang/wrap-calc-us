import 'package:wrap_calc_us/domain/models/quote_estimate.dart';
import 'package:wrap_calc_us/domain/models/vinyl_type.dart';
import 'package:wrap_calc_us/domain/models/wrap_estimate.dart';

/// Pure domain use case that turns a [WrapEstimate] and pricing parameters into
/// an itemized [QuoteEstimate].
class CalculateWrapQuote {
  const CalculateWrapQuote();

  /// Suggests a realistic US shop labor cost (USD) scaled by wrapped net area
  /// and vinyl complexity.
  double suggestLaborUsd({
    required WrapEstimate wrapEstimate,
    required VinylType vinylType,
  }) {
    if (wrapEstimate.netAreaSqFt <= 0) return 0.0;
    // Baseline ~$7.50 / sq ft net for standard cast vinyl (~$1,750 on a Camry).
    final raw = wrapEstimate.netAreaSqFt * 7.50 * vinylType.laborMultiplier;
    // Round cleanly to nearest $25 increment.
    return ((raw / 25.0).round() * 25.0).clamp(75.0, 25000.0);
  }

  QuoteEstimate call({
    required WrapEstimate wrapEstimate,
    required VinylType vinylType,
    double? pricePerLinearFtUsd,
    double laborCostUsd = 0.0,
    double suppliesCostUsd = 0.0,
    double taxPercentage = 0.0,
    String shopName = 'WrapCalc Studio',
    String customerName = '',
    String customerPhone = '',
    String notes = '',
    DateTime? createdAt,
  }) {
    final unitPrice = (pricePerLinearFtUsd ?? vinylType.defaultPricePerLinearFtUsd)
        .clamp(0.0, 10000.0);
    final safeLabor = laborCostUsd.clamp(0.0, 100000.0);
    final safeSupplies = suppliesCostUsd.clamp(0.0, 50000.0);
    final safeTax = taxPercentage.clamp(0.0, 0.35);

    // Scale material price proportionally if roll width differs from standard 60".
    final widthScale = wrapEstimate.rollWidthIn / 60.0;
    final materialCost =
        wrapEstimate.recommendedOrderFeet * unitPrice * widthScale;

    final subtotal = materialCost + safeLabor + safeSupplies;
    final taxAmount = subtotal * safeTax;
    final total = subtotal + taxAmount;

    return QuoteEstimate(
      wrapEstimate: wrapEstimate,
      vinylType: vinylType,
      pricePerLinearFtUsd: unitPrice,
      materialCostUsd: _round2(materialCost),
      laborCostUsd: _round2(safeLabor),
      suppliesCostUsd: _round2(safeSupplies),
      subtotalUsd: _round2(subtotal),
      taxPercentage: safeTax,
      taxAmountUsd: _round2(taxAmount),
      totalUsd: _round2(total),
      shopName: shopName.trim().isEmpty ? 'WrapCalc Studio' : shopName.trim(),
      customerName: customerName.trim(),
      customerPhone: customerPhone.trim(),
      notes: notes.trim(),
      createdAt: createdAt ?? DateTime.now(),
    );
  }

  double _round2(double value) => double.parse(value.toStringAsFixed(2));
}
