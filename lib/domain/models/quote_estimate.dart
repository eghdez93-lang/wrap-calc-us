import 'package:wrap_calc_us/domain/models/vinyl_type.dart';
import 'package:wrap_calc_us/domain/models/wrap_estimate.dart';

/// Immutable commercial quote breakdown generated from a [WrapEstimate].
class QuoteEstimate {
  const QuoteEstimate({
    required this.wrapEstimate,
    required this.vinylType,
    required this.pricePerLinearFtUsd,
    required this.materialCostUsd,
    required this.laborCostUsd,
    required this.suppliesCostUsd,
    required this.subtotalUsd,
    required this.taxPercentage,
    required this.taxAmountUsd,
    required this.totalUsd,
    required this.shopName,
    required this.customerName,
    required this.customerPhone,
    required this.notes,
    required this.createdAt,
  });

  final WrapEstimate wrapEstimate;
  final VinylType vinylType;
  final double pricePerLinearFtUsd;
  final double materialCostUsd;
  final double laborCostUsd;
  final double suppliesCostUsd;
  final double subtotalUsd;
  final double taxPercentage;
  final double taxAmountUsd;
  final double totalUsd;
  final String shopName;
  final String customerName;
  final String customerPhone;
  final String notes;
  final DateTime createdAt;
}
