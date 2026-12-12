import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';
import 'package:wrap_calc_us/domain/models/wrap_panel.dart';
import 'package:wrap_calc_us/ui/core/widgets/unit_toggle_button.dart';
import 'package:wrap_calc_us/ui/features/calculator/view_models/calculator_view_model.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/widgets/material_summary_card.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/widgets/quote_export_sheet.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/widgets/quote_section_card.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/widgets/vehicle_blueprint_card.dart';
import 'package:wrap_calc_us/ui/features/catalog/view_models/catalog_view_model.dart';
import 'package:wrap_calc_us/ui/features/catalog/views/vehicle_form_sheet.dart';

/// Friendly, visual vinyl wrapping calculator with an interactive tappable
/// vehicle diagram, compact 2-column panel grid, plain-Spanish roll settings,
/// and instant PDF / WhatsApp quote export.
class CalculatorScreen extends StatelessWidget {
  const CalculatorScreen({
    super.key,
    required this.calculatorViewModel,
    required this.catalogViewModel,
    required this.onPickFromCatalog,
  });

  final CalculatorViewModel calculatorViewModel;
  final CatalogViewModel catalogViewModel;
  final VoidCallback onPickFromCatalog;

  static const List<double> _rollWidthsIn = [48.0, 54.0, 60.0];

  Future<void> _editSelectedVehicle(
    BuildContext context,
    Vehicle vehicle,
  ) async {
    final edited = await VehicleFormSheet.show(
      context,
      unitSystem: calculatorViewModel.unitSystem,
      initialVehicle: vehicle,
    );
    if (edited == null) return;
    final saved = await catalogViewModel.saveVehicle(edited);
    calculatorViewModel.selectVehicle(saved);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: calculatorViewModel,
      builder: (context, _) {
        final unit = calculatorViewModel.unitSystem;
        final vehicle = calculatorViewModel.selectedVehicle;
        final estimate = calculatorViewModel.estimate;
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Calculador de Wrapping',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              UnitToggleButton(
                unitSystem: unit,
                onToggle: calculatorViewModel.toggleUnitSystem,
              ),
              if (estimate != null)
                IconButton(
                  tooltip: 'Crear presupuesto PDF / WhatsApp',
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => QuoteExportSheet.show(
                    context,
                    viewModel: calculatorViewModel,
                  ),
                ),
            ],
          ),
          body: vehicle == null || estimate == null
              ? _EmptyVehicleState(onPickFromCatalog: onPickFromCatalog)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    // Selected vehicle header card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.directions_car_rounded,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    vehicle.displayName,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    vehicle.subtitle,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'L ${unit.formatVehicleDimension(vehicle.lengthIn)}  ×  '
                                    'A ${unit.formatVehicleDimension(vehicle.widthIn)}  ×  '
                                    'H ${unit.formatVehicleDimension(vehicle.heightIn)}',
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Editar medidas',
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () =>
                                  _editSelectedVehicle(context, vehicle),
                            ),
                            FilledButton.tonal(
                              onPressed: onPickFromCatalog,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Cambiar'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Hero result card
                    MaterialSummaryCard(
                      estimate: estimate,
                      unitSystem: unit,
                    ),
                    const SizedBox(height: 12),

                    // Tappable interactive vehicle blueprint
                    VehicleBlueprintCard(
                      selectedPanels: estimate.selectedPanels,
                      coverageRatio: estimate.coverageRatio,
                      onTogglePanel: calculatorViewModel.togglePanel,
                    ),
                    const SizedBox(height: 12),

                    // Compact 2-column zone selector with presets
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.grid_view_rounded,
                                    size: 18, color: scheme.primary),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '¿Qué zonas vas a cubrir?',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${estimate.selectedPanels.length}/${WrapPanel.values.length}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _PresetChip(
                                    label: 'Completo',
                                    selected: estimate.isFullWrap,
                                    onTap: () => calculatorViewModel
                                        .applyPanelPreset(WrapPanel.fullWrap),
                                  ),
                                  const SizedBox(width: 8),
                                  _PresetChip(
                                    label: 'Sin techo',
                                    selected: _sameSet(
                                      estimate.selectedPanels,
                                      WrapPanel.fullWrapNoRoof,
                                    ),
                                    onTap: () => calculatorViewModel
                                        .applyPanelPreset(
                                      WrapPanel.fullWrapNoRoof,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _PresetChip(
                                    label: 'Solo frente',
                                    selected: _sameSet(
                                      estimate.selectedPanels,
                                      WrapPanel.frontEnd,
                                    ),
                                    onTap: () => calculatorViewModel
                                        .applyPanelPreset(WrapPanel.frontEnd),
                                  ),
                                  const SizedBox(width: 8),
                                  _PresetChip(
                                    label: 'Capó + Techo',
                                    selected: _sameSet(
                                      estimate.selectedPanels,
                                      WrapPanel.roofAndHood,
                                    ),
                                    onTap: () => calculatorViewModel
                                        .applyPanelPreset(
                                      WrapPanel.roofAndHood,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _PresetChip(
                                    label: 'Limpiar',
                                    selected: estimate.selectedPanels.isEmpty,
                                    onTap: calculatorViewModel.clearPanels,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            _CompactPanelGrid(
                              selectedPanels: estimate.selectedPanels,
                              panelAreasSqFt: estimate.panelNetAreasSqFt,
                              unit: unit,
                              onToggle: calculatorViewModel.togglePanel,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Plain-Spanish roll & margin settings
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.tune_rounded,
                                    size: 18, color: scheme.primary),
                                const SizedBox(width: 6),
                                Text(
                                  'Ajustes del rollo y margen extra',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Ancho del rollo',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: _rollWidthsIn.map((w) {
                                final isStandard = w == 60.0;
                                final label = isStandard
                                    ? '${unit.formatRollWidth(w)} (Estándar)'
                                    : unit.formatRollWidth(w);
                                return ChoiceChip(
                                  label: Text(label),
                                  selected:
                                      calculatorViewModel.rollWidthIn == w,
                                  onSelected: (_) =>
                                      calculatorViewModel.setRollWidthIn(w),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Margen para cortes y curvas',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        scheme.primary.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '+${(calculatorViewModel.wastePercentage * 100).round()}%',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: calculatorViewModel.wastePercentage,
                              min: 0.05,
                              max: 0.35,
                              divisions: 6,
                              label:
                                  '${(calculatorViewModel.wastePercentage * 100).round()}%',
                              onChanged: calculatorViewModel.setWastePercentage,
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                ChoiceChip(
                                  label: const Text('Ajustado 15%'),
                                  selected: (calculatorViewModel.wastePercentage -
                                              0.15)
                                          .abs() <
                                      0.01,
                                  onSelected: (_) => calculatorViewModel
                                      .setWastePercentage(0.15),
                                ),
                                ChoiceChip(
                                  label: const Text('Recomendado 20%'),
                                  selected: (calculatorViewModel.wastePercentage -
                                              0.20)
                                          .abs() <
                                      0.01,
                                  onSelected: (_) => calculatorViewModel
                                      .setWastePercentage(0.20),
                                ),
                                ChoiceChip(
                                  label: const Text('Seguro 25%'),
                                  selected: (calculatorViewModel.wastePercentage -
                                              0.25)
                                          .abs() <
                                      0.01,
                                  onSelected: (_) => calculatorViewModel
                                      .setWastePercentage(0.25),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Incluir marcos de puertas'),
                              subtitle: const Text(
                                'Agrega +12% para bordes interiores visibles al abrir',
                              ),
                              value: calculatorViewModel.includeDoorJambs,
                              onChanged:
                                  calculatorViewModel.setIncludeDoorJambs,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Vinyl cost estimator & PDF/WhatsApp quote card
                    QuoteSectionCard(viewModel: calculatorViewModel),
                  ],
                ),
        );
      },
    );
  }

  static bool _sameSet(Set<WrapPanel> a, Set<WrapPanel> b) {
    return a.length == b.length && a.containsAll(b);
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

/// Compact 2-column grid of tappable panel tiles displaying name, net area,
/// and active checkmark.
class _CompactPanelGrid extends StatelessWidget {
  const _CompactPanelGrid({
    required this.selectedPanels,
    required this.panelAreasSqFt,
    required this.unit,
    required this.onToggle,
  });

  final Set<WrapPanel> selectedPanels;
  final Map<WrapPanel, double> panelAreasSqFt;
  final UnitSystem unit;
  final ValueChanged<WrapPanel> onToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final panels = WrapPanel.values;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: panels.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.55,
      ),
      itemBuilder: (context, index) {
        final panel = panels[index];
        final isSelected = selectedPanels.contains(panel);
        final area = unit.formatArea(panelAreasSqFt[panel] ?? 0.0);

        return InkWell(
          onTap: () => onToggle(panel),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? scheme.primary.withValues(alpha: 0.14)
                  : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? scheme.primary
                    : scheme.outlineVariant.withValues(alpha: 0.45),
                width: isSelected ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        panel.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                      ),
                      Text(
                        area,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: isSelected
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmptyVehicleState extends StatelessWidget {
  const _EmptyVehicleState({required this.onPickFromCatalog});

  final VoidCallback onPickFromCatalog;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.directions_car_outlined,
                size: 40,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Elige un vehículo para empezar',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Calcularemos el metraje de vinilo, el mapa interactivo de zonas y el presupuesto.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onPickFromCatalog,
              icon: const Icon(Icons.search),
              label: const Text('Buscar vehículo'),
            ),
          ],
        ),
      ),
    );
  }
}
