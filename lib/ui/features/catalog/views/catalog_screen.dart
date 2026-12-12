import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';
import 'package:wrap_calc_us/ui/core/widgets/unit_toggle_button.dart';
import 'package:wrap_calc_us/ui/features/calculator/view_models/calculator_view_model.dart';
import 'package:wrap_calc_us/ui/features/catalog/view_models/catalog_view_model.dart';
import 'package:wrap_calc_us/ui/features/catalog/views/csv_import_export_sheet.dart';
import 'package:wrap_calc_us/ui/features/catalog/views/nhtsa_search_sheet.dart';
import 'package:wrap_calc_us/ui/features/catalog/views/vehicle_form_sheet.dart';

/// Clean, focused Home screen displaying only:
/// - Search bar
/// - 4 structured filters (Marca, Modelo, Año, Estilo)
/// - Recent queries by default (or compact matching results when searching/filtering)
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    required this.catalogViewModel,
    required this.calculatorViewModel,
    required this.onVehicleSelected,
  });

  final CatalogViewModel catalogViewModel;
  final CalculatorViewModel calculatorViewModel;
  final ValueChanged<Vehicle> onVehicleSelected;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openVehicleForm([Vehicle? vehicle]) async {
    final result = await VehicleFormSheet.show(
      context,
      unitSystem: widget.calculatorViewModel.unitSystem,
      initialVehicle: vehicle,
    );
    if (result == null || !mounted) return;
    final saved = await widget.catalogViewModel.saveVehicle(result);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Guardado: ${saved.displayName} (${saved.yearRangeLabel})'),
        action: SnackBarAction(
          label: 'Calcular',
          onPressed: () => widget.onVehicleSelected(saved),
        ),
      ),
    );
  }

  Future<void> _showPickerSheet<T>({
    required String title,
    required List<T> items,
    required T? currentValue,
    required String Function(T) labelBuilder,
    required ValueChanged<T?> onSelected,
  }) async {
    final chosen = await showModalBottomSheet<Object?>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const Spacer(),
                    if (currentValue != null)
                      TextButton(
                        onPressed: () => Navigator.pop(context, _clearSentinel),
                        child: const Text('Todos'),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final selected = item == currentValue;
                    return ListTile(
                      title: Text(labelBuilder(item)),
                      trailing: selected
                          ? Icon(
                              Icons.check,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () => Navigator.pop(context, item),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (chosen == null) return;
    if (identical(chosen, _clearSentinel)) {
      onSelected(null);
    } else {
      onSelected(chosen as T);
    }
  }

  static const Object _clearSentinel = Object();

  @override
  Widget build(BuildContext context) {
    final catalogVm = widget.catalogViewModel;
    final calcVm = widget.calculatorViewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([catalogVm, calcVm]),
      builder: (context, _) {
        final unit = calcVm.unitSystem;
        final showResults = catalogVm.hasActiveFilter;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'WrapCalc USA',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              UnitToggleButton(
                unitSystem: unit,
                onToggle: calcVm.toggleUnitSystem,
              ),
              PopupMenuButton<String>(
                tooltip: 'Más opciones',
                onSelected: (action) {
                  switch (action) {
                    case 'nhtsa':
                      NhtsaSearchSheet.show(
                        context,
                        viewModel: catalogVm,
                        unitSystem: unit,
                        onVehicleSaved: widget.onVehicleSelected,
                      );
                    case 'add':
                      _openVehicleForm();
                    case 'csv':
                      CsvImportExportSheet.show(
                        context,
                        viewModel: catalogVm,
                      );
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'nhtsa',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.public),
                      title: Text('Buscar en NHTSA USA'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'add',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.add_circle_outline),
                      title: Text('Agregar vehículo manual'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'csv',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.table_chart_outlined),
                      title: Text('Importar / Exportar CSV'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: catalogVm.isLoading
              ? const Center(child: CircularProgressIndicator())
              : CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Search bar
                            TextField(
                              controller: _searchCtrl,
                              onChanged: catalogVm.setSearchQuery,
                              decoration: InputDecoration(
                                hintText: 'Buscar vehículo (ej. Camry, F-150, 2024)...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: catalogVm.searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          catalogVm.setSearchQuery('');
                                        },
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 12),

                            // 4 Filters Grid: Marca, Modelo, Año, Estilo
                            Row(
                              children: [
                                Expanded(
                                  child: _FilterDropdownTile(
                                    label: 'Marca',
                                    value: catalogVm.selectedMake,
                                    onTap: () => _showPickerSheet<String>(
                                      title: 'Seleccionar marca',
                                      items: catalogVm.makes,
                                      currentValue: catalogVm.selectedMake,
                                      labelBuilder: (m) => m,
                                      onSelected: catalogVm.setSelectedMake,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _FilterDropdownTile(
                                    label: 'Modelo',
                                    value: catalogVm.selectedModel,
                                    onTap: () => _showPickerSheet<String>(
                                      title: catalogVm.selectedMake == null
                                          ? 'Seleccionar modelo'
                                          : 'Modelos de ${catalogVm.selectedMake}',
                                      items: catalogVm.models,
                                      currentValue: catalogVm.selectedModel,
                                      labelBuilder: (m) => m,
                                      onSelected: catalogVm.setSelectedModel,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _FilterDropdownTile(
                                    label: 'Año',
                                    value: catalogVm.selectedYear?.toString(),
                                    onTap: () => _showPickerSheet<int>(
                                      title: 'Seleccionar año',
                                      items: catalogVm.years,
                                      currentValue: catalogVm.selectedYear,
                                      labelBuilder: (y) => '$y',
                                      onSelected: catalogVm.setSelectedYear,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _FilterDropdownTile(
                                    label: 'Estilo',
                                    value: catalogVm.selectedBodyStyle?.label,
                                    onTap: () => _showPickerSheet<BodyStyle>(
                                      title: 'Seleccionar estilo',
                                      items: BodyStyle.values,
                                      currentValue: catalogVm.selectedBodyStyle,
                                      labelBuilder: (s) => s.label,
                                      onSelected:
                                          catalogVm.setSelectedBodyStyle,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Section Header
                            Row(
                              children: [
                                Text(
                                  showResults
                                      ? 'Resultados (${catalogVm.vehicles.length})'
                                      : 'Consultas recientes',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const Spacer(),
                                if (showResults)
                                  TextButton(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      catalogVm.clearFilters();
                                    },
                                    child: const Text('Limpiar filtros'),
                                  )
                                else if (catalogVm.recentVehicles.isNotEmpty)
                                  TextButton(
                                    onPressed: catalogVm.clearRecentVehicles,
                                    child: const Text('Borrar historial'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Content list: Recent Queries OR Active Search/Filter Results
                    if (showResults)
                      ..._buildResultsSlivers(context, catalogVm, calcVm, unit)
                    else
                      ..._buildRecentsSlivers(context, catalogVm, calcVm, unit),
                  ],
                ),
        );
      },
    );
  }

  List<Widget> _buildRecentsSlivers(
    BuildContext context,
    CatalogViewModel catalogVm,
    CalculatorViewModel calcVm,
    UnitSystem unit,
  ) {
    final recents = catalogVm.recentVehicles;
    if (recents.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history,
                    size: 44,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Aún no hay consultas recientes',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Usa la barra de búsqueda o selecciona Marca, Modelo, Año o Estilo para estimar un vehículo.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        sliver: SliverList.separated(
          itemCount: recents.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) => _CompactVehicleRow(
            vehicle: recents[index],
            calcVm: calcVm,
            unit: unit,
            onTap: () => widget.onVehicleSelected(recents[index]),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildResultsSlivers(
    BuildContext context,
    CatalogViewModel catalogVm,
    CalculatorViewModel calcVm,
    UnitSystem unit,
  ) {
    if (catalogVm.vehicles.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.search_off, size: 44),
                  const SizedBox(height: 12),
                  const Text(
                    'No se encontraron modelos con esos filtros.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          catalogVm.clearFilters();
                        },
                        child: const Text('Limpiar filtros'),
                      ),
                      FilledButton.icon(
                        onPressed: () => NhtsaSearchSheet.show(
                          context,
                          viewModel: catalogVm,
                          unitSystem: unit,
                          onVehicleSaved: widget.onVehicleSelected,
                        ),
                        icon: const Icon(Icons.public, size: 18),
                        label: const Text('Buscar en NHTSA USA'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        sliver: SliverList.separated(
          itemCount: catalogVm.vehicles.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) => _CompactVehicleRow(
            vehicle: catalogVm.vehicles[index],
            calcVm: calcVm,
            unit: unit,
            onTap: () => widget.onVehicleSelected(catalogVm.vehicles[index]),
          ),
        ),
      ),
    ];
  }
}

class _FilterDropdownTile extends StatelessWidget {
  const _FilterDropdownTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasValue = value != null && value!.isNotEmpty;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: hasValue
              ? scheme.primaryContainer.withValues(alpha: 0.45)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasValue
                ? scheme.primary
                : scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: hasValue
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    hasValue ? value! : 'Todos',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight:
                              hasValue ? FontWeight.w700 : FontWeight.normal,
                        ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down,
              size: 20,
              color: hasValue ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactVehicleRow extends StatelessWidget {
  const _CompactVehicleRow({
    required this.vehicle,
    required this.calcVm,
    required this.unit,
    required this.onTap,
  });

  final Vehicle vehicle;
  final CalculatorViewModel calcVm;
  final UnitSystem unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = calcVm.quickFullWrapEstimate(vehicle);
    final rollLabel = unit.formatRollLength(
      preview.recommendedOrderFeet.toDouble(),
      decimals: unit == UnitSystem.imperial ? 0 : 1,
    );
    final scheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.displayName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${vehicle.yearRangeLabel} • ${vehicle.bodyStyle.label}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '~$rollLabel',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scheme.onPrimaryContainer,
                      ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
