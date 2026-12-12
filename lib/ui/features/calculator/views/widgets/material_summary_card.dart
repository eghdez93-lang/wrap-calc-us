import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/wrap_estimate.dart';

/// Highlighted summary card displaying the recommended vinyl roll order length,
/// roll count equivalent, and net vs gross surface breakdown.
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

    return Card(
      color: scheme.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.bold,
                          color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        recommendedDisplay,
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      Text(
                        'Rollo de ${unitSystem.formatRollWidth(estimate.rollWidthIn)} de ancho (cálculo exacto: $exactLinearDisplay)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        estimate.fullRollsNeeded.toStringAsFixed(2),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.onPrimary,
                        ),
                      ),
                      Text(
                        'rollos ($fullRollLengthLabel)',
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
            Divider(color: scheme.onPrimaryContainer.withValues(alpha: 0.2)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Superficie neta',
                    value: unitSystem.formatArea(estimate.netAreaSqFt),
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: 'Desperdicio (+$wastePct%)',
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
