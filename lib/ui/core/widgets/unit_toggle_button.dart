import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';

/// Compact, friendly pill switcher toggling between Imperial (`ft / in`)
/// and Metric (`m / mm`).
class UnitToggleButton extends StatelessWidget {
  const UnitToggleButton({
    super.key,
    required this.unitSystem,
    required this.onToggle,
  });

  final UnitSystem unitSystem;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final isImperial = unitSystem == UnitSystem.imperial;
    final scheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: 'Cambiar entre Imperial (ft/in) y Métrico (m/mm)',
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.straighten, size: 15, color: scheme.primary),
              const SizedBox(width: 5),
              Text(
                isImperial ? 'ft / in' : 'm / mm',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
