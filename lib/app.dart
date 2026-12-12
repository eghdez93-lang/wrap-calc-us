import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/data/repositories/vehicle_repository.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';
import 'package:wrap_calc_us/ui/core/theme/app_theme.dart';
import 'package:wrap_calc_us/ui/features/calculator/view_models/calculator_view_model.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/calculator_screen.dart';
import 'package:wrap_calc_us/ui/features/catalog/view_models/catalog_view_model.dart';
import 'package:wrap_calc_us/ui/features/catalog/views/catalog_screen.dart';

/// Root Flutter application widget for WrapCalc US.
class WrapCalcApp extends StatefulWidget {
  const WrapCalcApp({
    super.key,
    this.repository,
  });

  final VehicleRepository? repository;

  @override
  State<WrapCalcApp> createState() => _WrapCalcAppState();
}

class _WrapCalcAppState extends State<WrapCalcApp> {
  late final VehicleRepository _repository;
  late final CatalogViewModel _catalogViewModel;
  late final CalculatorViewModel _calculatorViewModel;

  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? VehicleRepository();
    _catalogViewModel = CatalogViewModel(repository: _repository);
    _calculatorViewModel = CalculatorViewModel();

    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _catalogViewModel.initialize();
    if (!mounted) return;
    if (_calculatorViewModel.selectedVehicle == null &&
        _catalogViewModel.vehicles.isNotEmpty) {
      _calculatorViewModel.selectVehicle(_catalogViewModel.vehicles.first);
    }
  }

  void _onVehicleSelected(Vehicle vehicle) {
    _catalogViewModel.recordRecentVehicle(vehicle);
    _calculatorViewModel.selectVehicle(vehicle);
    setState(() {
      _selectedTabIndex = 1;
    });
  }

  @override
  void dispose() {
    _catalogViewModel.dispose();
    _calculatorViewModel.dispose();
    if (widget.repository == null) {
      _repository.dispose();
      _repository.closeStore();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WrapCalc US',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: Scaffold(
        body: IndexedStack(
          index: _selectedTabIndex,
          children: [
            CatalogScreen(
              catalogViewModel: _catalogViewModel,
              calculatorViewModel: _calculatorViewModel,
              onVehicleSelected: _onVehicleSelected,
            ),
            CalculatorScreen(
              calculatorViewModel: _calculatorViewModel,
              catalogViewModel: _catalogViewModel,
              onPickFromCatalog: () => setState(() => _selectedTabIndex = 0),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedTabIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedTabIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(Icons.calculate),
              label: 'Calculador',
            ),
          ],
        ),
      ),
    );
  }
}
