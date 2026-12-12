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

/// Friendly, uncluttered Home screen displaying:
/// - Compact welcoming prompt
/// - Full-width search bar
/// - 4 intuitive filters (Marca, Modelo, Año, Estilo) with searchable pickers
///   and one-tap individual clear buttons
/// - Recent queries (with quick starter shortcuts on first visit) or matching results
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

  static const Object _clearSentinel = Object();
  static const List<String> _quickStarterTerms = [
    'Camry',
    'F-150',
    'Model Y',
    'Civic',
  ];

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

  Future<void> _showSearchablePickerSheet<T>({
    required String title,
    required List<T> items,
    required T? currentValue,
    required String Function(T) labelBuilder,
    required ValueChanged<T?> onSelected,
    bool enableSearch = true,
  }) async {
    final chosen = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _SearchablePickerSheet<T>(
        title: title,
        items: items,
        currentValue: currentValue,
        labelBuilder: labelBuilder,
        clearSentinel: _clearSentinel,
        enableSearch: enableSearch && items.length > 8,
      ),
    );

    if (chosen == null) return;
    if (identical(chosen, _clearSentinel)) {
      onSelected(null);
    } else {
      onSelected(chosen as T);
    }
  }

  void _applyQuickSearch(String term) {
    _searchCtrl.text = term;
    widget.catalogViewModel.setSearchQuery(term);
  }

  IconData _iconForBodyStyle(BodyStyle style) {
    return switch (style) {
      BodyStyle.sedan || BodyStyle.hatchback || BodyStyle.wagon =>
        Icons.directions_car_filled_outlined,
      BodyStyle.coupe || BodyStyle.convertible => Icons.sports_score,
      BodyStyle.compactSuv ||
      BodyStyle.midsizeSuv ||
      BodyStyle.fullSizeSuv =>
        Icons.directions_car_outlined,
      BodyStyle.midsizePickup || BodyStyle.fullSizePickup =>
        Icons.local_shipping_outlined,
      BodyStyle.minivan || BodyStyle.cargoVan => Icons.airport_shuttle_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final catalogVm = widget.catalogViewModel;
    final calcVm = widget.calculatorViewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([catalogVm, calcVm]),
      builder: (context, _) {
        final unit = calcVm.unitSystem;
        final showResults = catalogVm.hasActiveFilter;
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.layers_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 9),
                const Text(
                  'WrapCalc USA',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            actions: [
              UnitToggleButton(
                unitSystem: unit,
                onToggle: calcVm.toggleUnitSystem,
              ),
              PopupMenuButton<String>(
                tooltip: 'Más opciones',
                icon: const Icon(Icons.more_vert),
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
                      subtitle: Text('Por marca/año o código VIN'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'add',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.add_circle_outline),
                      title: Text('Agregar vehículo manual'),
                      subtitle: Text('Ingresa tus propias medidas'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'csv',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.table_chart_outlined),
                      title: Text('Importar / Exportar CSV'),
                      subtitle: Text('Carga masiva de modelos'),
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
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Friendly prompt header
                            Text(
                              '¿Qué auto vas a wrapear?',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Busca por nombre o elige marca, modelo, año y estilo.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Clean full-width Search Bar
                            TextField(
                              controller: _searchCtrl,
                              onChanged: catalogVm.setSearchQuery,
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                hintText: 'Ej. Toyota Camry, F-150, Model Y...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: catalogVm.searchQuery.isNotEmpty
                                    ? IconButton(
                                        tooltip: 'Borrar búsqueda',
                                        icon: const Icon(Icons.close),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          catalogVm.setSearchQuery('');
                                        },
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 12),

                            // 4 Intuitive Filters (2x2 Grid with icons & inline clear)
                            Row(
                              children: [
                                Expanded(
                                  child: _FilterDropdownTile(
                                    icon: Icons.directions_car_outlined,
                                    label: 'Marca',
                                    value: catalogVm.selectedMake,
                                    onTap: () =>
                                        _showSearchablePickerSheet<String>(
                                      title: 'Elegir marca',
                                      items: catalogVm.makes,
                                      currentValue: catalogVm.selectedMake,
                                      labelBuilder: (m) => m,
                                      onSelected: catalogVm.setSelectedMake,
                                    ),
                                    onClear: catalogVm.selectedMake != null
                                        ? () => catalogVm.setSelectedMake(null)
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _FilterDropdownTile(
                                    icon: Icons.commute_outlined,
                                    label: 'Modelo',
                                    value: catalogVm.selectedModel,
                                    onTap: () =>
                                        _showSearchablePickerSheet<String>(
                                      title: catalogVm.selectedMake == null
                                          ? 'Elegir modelo'
                                          : 'Modelos de ${catalogVm.selectedMake}',
                                      items: catalogVm.models,
                                      currentValue: catalogVm.selectedModel,
                                      labelBuilder: (m) => m,
                                      onSelected: catalogVm.setSelectedModel,
                                    ),
                                    onClear: catalogVm.selectedModel != null
                                        ? () => catalogVm.setSelectedModel(null)
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _FilterDropdownTile(
                                    icon: Icons.calendar_today_outlined,
                                    label: 'Año',
                                    value: catalogVm.selectedYear?.toString(),
                                    onTap: () =>
                                        _showSearchablePickerSheet<int>(
                                      title: 'Elegir año',
                                      items: catalogVm.years,
                                      currentValue: catalogVm.selectedYear,
                                      labelBuilder: (y) => '$y',
                                      onSelected: catalogVm.setSelectedYear,
                                      enableSearch: false,
                                    ),
                                    onClear: catalogVm.selectedYear != null
                                        ? () => catalogVm.setSelectedYear(null)
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _FilterDropdownTile(
                                    icon: Icons.category_outlined,
                                    label: 'Estilo',
                                    value: catalogVm.selectedBodyStyle?.label,
                                    isLocked:
                                        catalogVm.isBodyStyleLockedToSingle,
                                    onTap: catalogVm.isBodyStyleLockedToSingle
                                        ? null
                                        : () =>
                                            _showSearchablePickerSheet<BodyStyle>(
                                              title: 'Estilos disponibles',
                                              items:
                                                  catalogVm.availableBodyStyles,
                                              currentValue:
                                                  catalogVm.selectedBodyStyle,
                                              labelBuilder: (s) => s.label,
                                              onSelected: catalogVm
                                                  .setSelectedBodyStyle,
                                              enableSearch: false,
                                            ),
                                    onClear: catalogVm.selectedBodyStyle !=
                                                null &&
                                            !catalogVm.isBodyStyleLockedToSingle
                                        ? () => catalogVm
                                            .setSelectedBodyStyle(null)
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Section Header
                            Row(
                              children: [
                                Icon(
                                  showResults
                                      ? Icons.filter_alt_outlined
                                      : Icons.history_rounded,
                                  size: 18,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  showResults
                                      ? 'Resultados (${catalogVm.vehicles.length})'
                                      : 'Consultas recientes',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Spacer(),
                                if (showResults)
                                  TextButton.icon(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      catalogVm.clearFilters();
                                    },
                                    icon: const Icon(Icons.refresh, size: 16),
                                    label: const Text('Limpiar filtros'),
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (recents.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.history_rounded,
                        size: 28,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Aún no hay consultas recientes',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Cada vehículo que calcules aparecerá aquí para volver a abrirlo en un toque.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Prueba rápida:',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: _quickStarterTerms
                          .map(
                            (term) => ActionChip(
                              avatar: Icon(
                                Icons.search,
                                size: 15,
                                color: scheme.primary,
                              ),
                              label: Text(term),
                              onPressed: () => _applyQuickSearch(term),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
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
            icon: _iconForBodyStyle(recents[index].bodyStyle),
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
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.search_off_rounded, size: 36),
                    const SizedBox(height: 10),
                    Text(
                      'No encontramos ese modelo en el catálogo local',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Puedes buscarlo en la base oficial NHTSA de EE. UU. o agregar sus medidas manualmente.',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: () => NhtsaSearchSheet.show(
                            context,
                            viewModel: catalogVm,
                            unitSystem: unit,
                            onVehicleSaved: widget.onVehicleSelected,
                          ),
                          icon: const Icon(Icons.public, size: 18),
                          label: const Text('Buscar en NHTSA'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openVehicleForm(),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Agregar manual'),
                        ),
                      ],
                    ),
                  ],
                ),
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
            icon: _iconForBodyStyle(catalogVm.vehicles[index].bodyStyle),
            calcVm: calcVm,
            unit: unit,
            onTap: () => widget.onVehicleSelected(catalogVm.vehicles[index]),
          ),
        ),
      ),
    ];
  }
}

class _SearchablePickerSheet<T> extends StatefulWidget {
  const _SearchablePickerSheet({
    required this.title,
    required this.items,
    required this.currentValue,
    required this.labelBuilder,
    required this.clearSentinel,
    required this.enableSearch,
  });

  final String title;
  final List<T> items;
  final T? currentValue;
  final String Function(T) labelBuilder;
  final Object clearSentinel;
  final bool enableSearch;

  @override
  State<_SearchablePickerSheet<T>> createState() =>
      _SearchablePickerSheetState<T>();
}

class _SearchablePickerSheetState<T> extends State<_SearchablePickerSheet<T>> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _filter.trim().isEmpty
        ? widget.items
        : widget.items
            .where(
              (item) => widget
                  .labelBuilder(item)
                  .toLowerCase()
                  .contains(_filter.trim().toLowerCase()),
            )
            .toList();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  if (widget.currentValue != null)
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(context, widget.clearSentinel),
                      child: const Text('Todos'),
                    ),
                ],
              ),
            ),
            if (widget.enableSearch)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  autofocus: false,
                  onChanged: (value) => setState(() => _filter = value),
                  decoration: const InputDecoration(
                    hintText: 'Filtrar lista...',
                    prefixIcon: Icon(Icons.search, size: 20),
                    isDense: true,
                  ),
                ),
              ),
            const Divider(height: 1),
            Flexible(
              child: filtered.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Sin coincidencias'),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final selected = item == widget.currentValue;
                        return ListTile(
                          title: Text(
                            widget.labelBuilder(item),
                            style: TextStyle(
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                            ),
                          ),
                          trailing: selected
                              ? Icon(
                                  Icons.check_circle,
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
      ),
    );
  }
}

class _FilterDropdownTile extends StatelessWidget {
  const _FilterDropdownTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
    this.isLocked = false,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasValue = value != null && value!.isNotEmpty;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: hasValue
              ? scheme.primary.withValues(alpha: 0.14)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasValue
                ? scheme.primary
                : scheme.outlineVariant.withValues(alpha: 0.45),
            width: hasValue ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: hasValue ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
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
                          fontWeight: FontWeight.w600,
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
            if (isLocked && hasValue)
              Icon(Icons.check_circle_outline, size: 17, color: scheme.primary)
            else if (hasValue && onClear != null)
              GestureDetector(
                onTap: onClear,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close, size: 17, color: scheme.primary),
                ),
              )
            else
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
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
    required this.icon,
    required this.calcVm,
    required this.unit,
    required this.onTap,
  });

  final Vehicle vehicle;
  final IconData icon;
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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 20, color: scheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.displayName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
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
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '~$rollLabel',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onPrimaryContainer,
                      ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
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
