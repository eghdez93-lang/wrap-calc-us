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

/// Main catalog screen browsing local SQLite US vehicles with search,
/// body-style filters, NHTSA lookup, manual CRUD, and CSV import/export.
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

  Future<void> _confirmDelete(Vehicle vehicle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar vehículo'),
        content: Text('¿Eliminar ${vehicle.displayName} de tu base local?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true && vehicle.id != null) {
      await widget.catalogViewModel.deleteVehicle(vehicle.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogVm = widget.catalogViewModel;
    final calcVm = widget.calculatorViewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([catalogVm, calcVm]),
      builder: (context, _) {
        final unit = calcVm.unitSystem;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WrapCalc USA',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${catalogVm.totalCount} modelos en catálogo local',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            actions: [
              UnitToggleButton(
                unitSystem: unit,
                onToggle: calcVm.toggleUnitSystem,
              ),
              IconButton(
                tooltip: 'Buscar en catálogo oficial NHTSA USA',
                icon: const Icon(Icons.public),
                onPressed: () => NhtsaSearchSheet.show(
                  context,
                  viewModel: catalogVm,
                  unitSystem: unit,
                  onVehicleSaved: widget.onVehicleSelected,
                ),
              ),
              IconButton(
                tooltip: 'Importar / Exportar CSV',
                icon: const Icon(Icons.table_chart_outlined),
                onPressed: () => CsvImportExportSheet.show(
                  context,
                  viewModel: catalogVm,
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openVehicleForm(),
            icon: const Icon(Icons.add),
            label: const Text('Agregar auto'),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: catalogVm.setSearchQuery,
                        decoration: InputDecoration(
                          hintText: 'Buscar marca, modelo o año (ej. F-150, Civic, 2024)...',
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
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String?>(
                      tooltip: 'Filtrar por marca',
                      initialValue: catalogVm.selectedMake,
                      onSelected: catalogVm.setSelectedMake,
                      itemBuilder: (context) => [
                        const PopupMenuItem<String?>(
                          value: null,
                          child: Text('Todas las marcas'),
                        ),
                        ...catalogVm.makes.map(
                          (make) => PopupMenuItem<String?>(
                            value: make,
                            child: Text(make),
                          ),
                        ),
                      ],
                      child: Chip(
                        avatar: const Icon(Icons.filter_list, size: 16),
                        label: Text(catalogVm.selectedMake ?? 'Marca'),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('Todos'),
                        selected: catalogVm.selectedBodyStyle == null,
                        onSelected: (_) => catalogVm.setSelectedBodyStyle(null),
                      ),
                    ),
                    ...BodyStyle.values.map(
                      (style) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(style.label),
                          selected: catalogVm.selectedBodyStyle == style,
                          onSelected: (selected) => catalogVm
                              .setSelectedBodyStyle(selected ? style : null),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: _buildBodyList(context, catalogVm, calcVm, unit),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBodyList(
    BuildContext context,
    CatalogViewModel catalogVm,
    CalculatorViewModel calcVm,
    UnitSystem unit,
  ) {
    if (catalogVm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (catalogVm.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            catalogVm.errorMessage!,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      );
    }

    if (catalogVm.vehicles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.directions_car_outlined, size: 52),
              const SizedBox(height: 12),
              const Text(
                'No encontramos modelos con ese filtro en tu base local.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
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
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      itemCount: catalogVm.vehicles.length,
      itemBuilder: (context, index) {
        final vehicle = catalogVm.vehicles[index];
        final isSelected = calcVm.selectedVehicle?.id == vehicle.id;
        final preview = calcVm.quickFullWrapEstimate(vehicle);

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context)
                        .colorScheme
                        .outlineVariant
                        .withValues(alpha: 0.5),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: InkWell(
              onTap: () => widget.onVehicleSelected(vehicle),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                              const SizedBox(height: 2),
                              Text(
                                vehicle.subtitle,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '~${unit.formatRollLength(preview.recommendedOrderFeet.toDouble(), decimals: unit == UnitSystem.imperial ? 0 : 1)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                    ),
                              ),
                              Text(
                                'Full wrap ${unit.formatRollWidth(calcVm.rollWidthIn)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              _openVehicleForm(vehicle);
                            } else if (action == 'delete') {
                              _confirmDelete(vehicle);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.edit),
                                title: Text('Editar dimensiones'),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.delete_outline),
                                title: Text('Eliminar'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _DimensionPill(
                          label: 'L',
                          value: unit.formatVehicleDimension(vehicle.lengthIn),
                        ),
                        _DimensionPill(
                          label: 'A',
                          value: unit.formatVehicleDimension(vehicle.widthIn),
                        ),
                        _DimensionPill(
                          label: 'H',
                          value: unit.formatVehicleDimension(vehicle.heightIn),
                        ),
                        _DimensionPill(
                          label: 'Fuente',
                          value: vehicle.source.label,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DimensionPill extends StatelessWidget {
  const _DimensionPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}
