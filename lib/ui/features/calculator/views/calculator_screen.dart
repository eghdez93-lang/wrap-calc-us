import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';
import 'package:wrap_calc_us/domain/models/wrap_panel.dart';
import 'package:wrap_calc_us/ui/core/widgets/unit_toggle_button.dart';
import 'package:wrap_calc_us/ui/features/calculator/view_models/calculator_view_model.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/widgets/material_summary_card.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/widgets/quote_section_card.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/widgets/vehicle_blueprint_card.dart';
import 'package:wrap_calc_us/ui/features/catalog/view_models/catalog_view_model.dart';
import 'package:wrap_calc_us/ui/features/catalog/views/vehicle_form_sheet.dart';

/// Interactive vinyl wrapping calculator screen allowing full/partial panel
/// selection, roll width selection, waste factor tuning, and door-jamb inclusion.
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

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Calculador de Wrapping',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: UnitToggleButton(
                  unitSystem: unit,
                  onToggle: calculatorViewModel.toggleUnitSystem,
                ),
              ),
            ],
          ),
          body: vehicle == null || estimate == null
              ? _EmptyVehicleState(onPickFromCatalog: onPickFromCatalog)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    // Selected vehicle header card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .secondaryContainer,
                              child: Icon(
                                Icons.directions_car,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSecondaryContainer,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    vehicle.displayName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    vehicle.subtitle,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'L ${unit.formatVehicleDimension(vehicle.lengthIn)}  ×  '
                                    'A ${unit.formatVehicleDimension(vehicle.widthIn)}  ×  '
                                    'H ${unit.formatVehicleDimension(vehicle.heightIn)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Editar medidas de este vehículo',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () =>
                                  _editSelectedVehicle(context, vehicle),
                            ),
                            IconButton(
                              tooltip: 'Cambiar vehículo',
                              icon: const Icon(Icons.swap_horiz),
                              onPressed: onPickFromCatalog,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Primary roll output card
                    MaterialSummaryCard(
                      estimate: estimate,
                      unitSystem: unit,
                    ),
                    const SizedBox(height: 12),

                    // Vinyl finish cost estimator & PDF / WhatsApp quote generator
                    QuoteSectionCard(viewModel: calculatorViewModel),
                    const SizedBox(height: 12),

                    // Visual top-down blueprint
                    VehicleBlueprintCard(
                      selectedPanels: estimate.selectedPanels,
                      coverageRatio: estimate.coverageRatio,
                      onTogglePanel: calculatorViewModel.togglePanel,
                    ),
                    const SizedBox(height: 12),

                    // Roll width & waste margin settings
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Parámetros del rollo y desperdicio',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Ancho del rollo de vinilo',
                              style: Theme.of(context).textTheme.labelMedium,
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
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Margen de desperdicio / solape',
                                    style:
                                        Theme.of(context).textTheme.labelMedium,
                                  ),
                                ),
                                Text(
                                  '${(calculatorViewModel.wastePercentage * 100).round()}%',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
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
                              children: [
                                ActionChip(
                                  label: const Text('15% Experto'),
                                  onPressed: () => calculatorViewModel
                                      .setWastePercentage(0.15),
                                ),
                                ActionChip(
                                  label: const Text('20% Estándar'),
                                  onPressed: () => calculatorViewModel
                                      .setWastePercentage(0.20),
                                ),
                                ActionChip(
                                  label: const Text('25% Complejo / Direccional'),
                                  onPressed: () => calculatorViewModel
                                      .setWastePercentage(0.25),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Incluir marcos de puertas'),
                              subtitle: const Text(
                                'Agrega +12% de superficie (door jambs)',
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

                    // Panel selector card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Selección por zonas / paneles',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                FilledButton.tonal(
                                  onPressed: () => calculatorViewModel
                                      .applyPanelPreset(WrapPanel.fullWrap),
                                  child: const Text('Wrap completo'),
                                ),
                                OutlinedButton(
                                  onPressed: () => calculatorViewModel
                                      .applyPanelPreset(WrapPanel.fullWrapNoRoof),
                                  child: const Text('Sin techo'),
                                ),
                                OutlinedButton(
                                  onPressed: () => calculatorViewModel
                                      .applyPanelPreset(WrapPanel.frontEnd),
                                  child: const Text('Frente'),
                                ),
                                OutlinedButton(
                                  onPressed: () => calculatorViewModel
                                      .applyPanelPreset(WrapPanel.roofAndHood),
                                  child: const Text('Capó + Techo'),
                                ),
                                TextButton(
                                  onPressed: calculatorViewModel.clearPanels,
                                  child: const Text('Limpiar'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Divider(height: 1),
                            ...WrapPanel.values.map((panel) {
                              final checked =
                                  estimate.selectedPanels.contains(panel);
                              final areaSqFt =
                                  estimate.panelNetAreasSqFt[panel] ?? 0.0;
                              return CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                value: checked,
                                onChanged: (_) =>
                                    calculatorViewModel.togglePanel(panel),
                                title: Text(panel.label),
                                subtitle: Text(panel.subtitle),
                                secondary: Text(
                                  unit.formatArea(areaSqFt),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: checked
                                            ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                            : Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                      ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.layers_outlined, size: 56),
            const SizedBox(height: 12),
            Text(
              'Selecciona un vehículo del catálogo USA',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'Calcularemos la superficie estimada por panel y los pies/metros de rollo de vinilo necesarios.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onPickFromCatalog,
              icon: const Icon(Icons.directions_car),
              label: const Text('Ir al catálogo'),
            ),
          ],
        ),
      ),
    );
  }
}
