import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/wrap_estimate.dart';

/// Highlighted hero summary card displaying the exact vinyl material to buy,
/// plain-language roll guidance, and net vs gross surface breakdown.
class MaterialSummaryCard extends StatelessWidget {
  const MaterialSummaryCard({
    super.key,
    required this.estimate,
    required this.unitSystem,
  });

  final WrapEstimate estimate;
  final UnitSystem unitSystem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wastePct = (estimate.wastePercentage * 100).round();

    final recommendedDisplay = unitSystem == UnitSystem.imperial
        ? '${estimate.recommendedOrderFeet} ft'
        : '${UnitSystem.feetToMeters(estimate.recommendedOrderFeet.toDouble()).toStringAsFixed(1)} m';

    final exactLinearDisplay = unitSystem.formatRollLength(
      estimate.linearRollFeet,
      decimals: 1,
    );

    final fullRollLengthLabel = unitSystem == UnitSystem.imperial
        ? '${estimate.standardRollLengthFt.toStringAsFixed(0)} ft'
        : '${UnitSystem.feetToMeters(estimate.standardRollLengthFt).toStringAsFixed(1)} m';

    final String rollHeadline;
    final String rollSubline;
    if (estimate.recommendedOrderFeet <= 0) {
      rollHeadline = '0 rollos';
      rollSubline = 'Elige al menos 1 zona';
    } else if (estimate.fullRollsNeeded <= 1.0) {
      final pctOfRoll = (estimate.fullRollsNeeded * 100).round();
      rollHeadline = 'Cabe en 1 rollo';
      rollSubline = '$pctOfRoll% de rollo ($fullRollLengthLabel)';
    } else {
      final wholeRolls = estimate.fullRollsNeeded.ceil();
      rollHeadline = '$wholeRolls rollos';
      rollSubline =
          '${estimate.fullRollsNeeded.toStringAsFixed(1)} × $fullRollLengthLabel';
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primaryContainer,
            scheme.primaryContainer.withValues(alpha: 0.75),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MATERIAL RECOMENDADO A PEDIR',
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 0.7,
                          fontWeight: FontWeight.w800,
                          color:
                              scheme.onPrimaryContainer.withValues(alpha: 0.75),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        recommendedDisplay,
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Rollo de ${unitSystem.formatRollWidth(estimate.rollWidthIn)} de ancho (cálculo exacto: $exactLinearDisplay)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color:
                              scheme.onPrimaryContainer.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        rollHeadline,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rollSubline,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.32),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _MetricTile(
                      label: 'Área real',
                      value: unitSystem.formatArea(estimate.netAreaSqFt),
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  Expanded(
                    child: _MetricTile(
                      label: 'Extra (+$wastePct%)',
                      value: unitSystem.formatArea(estimate.wasteAreaSqFt),
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  Expanded(
                    child: _MetricTile(
                      label: 'Total bruto',
                      value: unitSystem.formatArea(estimate.grossAreaSqFt),
                      color: scheme.onPrimaryContainer,
                      bold: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color.withValues(alpha: 0.78),
              ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
