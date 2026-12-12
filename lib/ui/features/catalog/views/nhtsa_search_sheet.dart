import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';
import 'package:wrap_calc_us/ui/features/catalog/view_models/catalog_view_model.dart';
import 'package:wrap_calc_us/ui/features/catalog/views/vehicle_form_sheet.dart';

/// Modal sheet to query the official US NHTSA vPIC catalog by Make + Year
/// or by 17-character VIN, and import models into local SQLite.
class NhtsaSearchSheet extends StatefulWidget {
  const NhtsaSearchSheet({
    super.key,
    required this.viewModel,
    required this.unitSystem,
    required this.onVehicleSaved,
  });

  final CatalogViewModel viewModel;
  final UnitSystem unitSystem;
  final ValueChanged<Vehicle> onVehicleSaved;

  static Future<void> show(
    BuildContext context, {
    required CatalogViewModel viewModel,
    required UnitSystem unitSystem,
    required ValueChanged<Vehicle> onVehicleSaved,
  }) {
    viewModel.clearNhtsaState();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => NhtsaSearchSheet(
        viewModel: viewModel,
        unitSystem: unitSystem,
        onVehicleSaved: onVehicleSaved,
      ),
    );
  }

  @override
  State<NhtsaSearchSheet> createState() => _NhtsaSearchSheetState();
}

class _NhtsaSearchSheetState extends State<NhtsaSearchSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _makeCtrl = TextEditingController(text: 'Toyota');
  final _yearCtrl = TextEditingController(text: '2025');
  final _vinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _makeCtrl.dispose();
    _yearCtrl.dispose();
    _vinCtrl.dispose();
    super.dispose();
  }

  Future<void> _importAndEdit(Vehicle draft) async {
    final edited = await VehicleFormSheet.show(
      context,
      unitSystem: widget.unitSystem,
      initialVehicle: draft,
    );
    if (edited == null || !mounted) return;
    final saved = await widget.viewModel.saveVehicle(edited);
    if (!mounted) return;
    widget.onVehicleSaved(saved);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.82,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Catálogo Oficial USA (NHTSA vPIC)',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Busca cualquier marca y año comercializado en EE. UU. o decodifica un VIN de 17 dígitos. Se precargan medidas promedio según carrocería para ajustar y guardar en SQLite.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Marca y Año'),
                Tab(text: 'Decodificar VIN'),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListenableBuilder(
                listenable: widget.viewModel,
                builder: (context, _) {
                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildMakeYearTab(context),
                      _buildVinTab(context),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMakeYearTab(BuildContext context) {
    final vm = widget.viewModel;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _makeCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Marca USA',
                  hintText: 'Ford, BMW, Rivian...',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _yearCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Año'),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              onPressed: vm.isSearchingNhtsa
                  ? null
                  : () {
                      final year =
                          int.tryParse(_yearCtrl.text.trim()) ?? 2025;
                      vm.searchNhtsaMakeYear(
                        make: _makeCtrl.text.trim(),
                        year: year,
                      );
                    },
              child: const Icon(Icons.search),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (vm.isSearchingNhtsa)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (vm.nhtsaError != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              vm.nhtsaError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          )
        else if (vm.nhtsaResults.isEmpty)
          const Expanded(
            child: Center(
              child: Text(
                'Ingresa una marca y año para consultar NHTSA en vivo.',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          Expanded(
            child: ListView.separated(
              itemCount: vm.nhtsaResults.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = vm.nhtsaResults[index];
                return ListTile(
                  title: Text('${item.makeName} ${item.modelName}'),
                  subtitle: Text(
                    'Año ${item.year} • Est. ${item.inferredBodyStyle.label}',
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: () =>
                        _importAndEdit(item.toEstimatedVehicle()),
                    child: const Text('Importar'),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildVinTab(BuildContext context) {
    final vm = widget.viewModel;
    final vinResult = vm.nhtsaVinResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _vinCtrl,
                textCapitalization: TextCapitalization.characters,
                maxLength: 17,
                decoration: const InputDecoration(
                  labelText: 'VIN de 17 caracteres',
                  hintText: 'Ej. 1FTFW1E84MFA00001',
                ),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              onPressed: vm.isSearchingNhtsa
                  ? null
                  : () => vm.decodeNhtsaVin(_vinCtrl.text),
              child: const Text('Buscar'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (vm.isSearchingNhtsa)
          const Center(child: CircularProgressIndicator())
        else if (vm.nhtsaError != null)
          Text(
            vm.nhtsaError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          )
        else if (vinResult != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${vinResult.year} ${vinResult.make} ${vinResult.model}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text('Carrocería NHTSA: ${vinResult.bodyClassRaw}'),
                  Text('Clasificación local: ${vinResult.bodyStyle.label}'),
                  if (vinResult.trim.isNotEmpty) Text('Trim: ${vinResult.trim}'),
                  if (vinResult.wheelbaseIn != null)
                    Text(
                      'Distancia entre ejes: ${widget.unitSystem.formatVehicleDimension(vinResult.wheelbaseIn!)}',
                    ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () =>
                        _importAndEdit(vinResult.toEstimatedVehicle()),
                    icon: const Icon(Icons.download_done),
                    label: const Text('Ajustar dimensiones y guardar'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
