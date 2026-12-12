import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';

/// Compact toggle chip switching between Imperial (in/ft) and Metric (mm/m).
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
    return ActionChip(
      avatar: const Icon(Icons.straighten, size: 16),
      label: Text(
        isImperial ? 'ft / in' : 'm / mm',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      tooltip: 'Cambiar entre Imperial (USA) y Métrico',
      onPressed: onToggle,
    );
  }
}
