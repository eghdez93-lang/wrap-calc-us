import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/vehicle.dart';

/// Modal bottom sheet to add a new US vehicle or edit an existing one.
///
/// Accepts dimensions in either US inches or millimeters depending on
/// [unitSystem], and stores them canonically in inches.
class VehicleFormSheet extends StatefulWidget {
  const VehicleFormSheet({
    super.key,
    required this.unitSystem,
    this.initialVehicle,
  });

  final UnitSystem unitSystem;
  final Vehicle? initialVehicle;

  static Future<Vehicle?> show(
    BuildContext context, {
    required UnitSystem unitSystem,
    Vehicle? initialVehicle,
  }) {
    return showModalBottomSheet<Vehicle>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => VehicleFormSheet(
        unitSystem: unitSystem,
        initialVehicle: initialVehicle,
      ),
    );
  }

  @override
  State<VehicleFormSheet> createState() => _VehicleFormSheetState();
}

class _VehicleFormSheetState extends State<VehicleFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _makeCtrl;
  late final TextEditingController _modelCtrl;
  late final TextEditingController _yearStartCtrl;
  late final TextEditingController _yearEndCtrl;
  late final TextEditingController _trimCtrl;
  late final TextEditingController _lengthCtrl;
  late final TextEditingController _widthCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _wheelbaseCtrl;
  late final TextEditingController _notesCtrl;

  late BodyStyle _bodyStyle;
  late bool _isMetricInput;

  @override
  void initState() {
    super.initState();
    _isMetricInput = widget.unitSystem == UnitSystem.metric;
    final v = widget.initialVehicle;
    final currentYear = DateTime.now().year;

    _bodyStyle = v?.bodyStyle ?? BodyStyle.sedan;
    _makeCtrl = TextEditingController(text: v?.make ?? '');
    _modelCtrl = TextEditingController(text: v?.model ?? '');
    _yearStartCtrl = TextEditingController(text: '${v?.yearStart ?? currentYear}');
    _yearEndCtrl = TextEditingController(text: '${v?.yearEnd ?? currentYear}');
    _trimCtrl = TextEditingController(text: v?.trim ?? '');
    _lengthCtrl = TextEditingController(
      text: v == null ? '' : _formatInputDim(v.lengthIn),
    );
    _widthCtrl = TextEditingController(
      text: v == null ? '' : _formatInputDim(v.widthIn),
    );
    _heightCtrl = TextEditingController(
      text: v == null ? '' : _formatInputDim(v.heightIn),
    );
    _wheelbaseCtrl = TextEditingController(
      text: v?.wheelbaseIn == null ? '' : _formatInputDim(v!.wheelbaseIn!),
    );
    _notesCtrl = TextEditingController(text: v?.notes ?? '');
  }

  String _formatInputDim(double inches) {
    return _isMetricInput
        ? UnitSystem.inchesToMm(inches).round().toString()
        : inches.toStringAsFixed(1);
  }

  double? _parseToInches(String text) {
    final value = double.tryParse(text.trim().replaceAll(',', '.'));
    if (value == null || value <= 0) return null;
    return _isMetricInput ? UnitSystem.mmToInches(value) : value;
  }

  void _applyBodyStyleDefaults() {
    setState(() {
      _lengthCtrl.text = _formatInputDim(_bodyStyle.defaultLengthIn);
      _widthCtrl.text = _formatInputDim(_bodyStyle.defaultWidthIn);
      _heightCtrl.text = _formatInputDim(_bodyStyle.defaultHeightIn);
    });
  }

  @override
  void dispose() {
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _yearStartCtrl.dispose();
    _yearEndCtrl.dispose();
    _trimCtrl.dispose();
    _lengthCtrl.dispose();
    _widthCtrl.dispose();
    _heightCtrl.dispose();
    _wheelbaseCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final yearStart = int.parse(_yearStartCtrl.text.trim());
    final yearEnd = int.tryParse(_yearEndCtrl.text.trim()) ?? yearStart;
    final lengthIn = _parseToInches(_lengthCtrl.text)!;
    final widthIn = _parseToInches(_widthCtrl.text)!;
    final heightIn = _parseToInches(_heightCtrl.text)!;
    final wheelbaseIn = _wheelbaseCtrl.text.trim().isEmpty
        ? null
        : _parseToInches(_wheelbaseCtrl.text);

    final initial = widget.initialVehicle;
    final result = Vehicle(
      id: initial?.id,
      make: _makeCtrl.text.trim(),
      model: _modelCtrl.text.trim(),
      yearStart: yearStart,
      yearEnd: yearEnd < yearStart ? yearStart : yearEnd,
      trim: _trimCtrl.text.trim(),
      bodyStyle: _bodyStyle,
      lengthIn: double.parse(lengthIn.toStringAsFixed(2)),
      widthIn: double.parse(widthIn.toStringAsFixed(2)),
      heightIn: double.parse(heightIn.toStringAsFixed(2)),
      wheelbaseIn: wheelbaseIn == null
          ? null
          : double.parse(wheelbaseIn.toStringAsFixed(2)),
      source: initial?.source ?? VehicleDataSource.manual,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final dimUnit = _isMetricInput ? 'mm' : 'in';
    final isEditing = widget.initialVehicle?.id != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing ? 'Editar vehículo' : 'Agregar vehículo',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('in')),
                      ButtonSegment(value: true, label: Text('mm')),
                    ],
                    selected: {_isMetricInput},
                    onSelectionChanged: (selection) {
                      final nextMetric = selection.first;
                      if (nextMetric == _isMetricInput) return;
                      final lIn = _parseToInches(_lengthCtrl.text);
                      final wIn = _parseToInches(_widthCtrl.text);
                      final hIn = _parseToInches(_heightCtrl.text);
                      final wbIn = _parseToInches(_wheelbaseCtrl.text);
                      setState(() {
                        _isMetricInput = nextMetric;
                        if (lIn != null) _lengthCtrl.text = _formatInputDim(lIn);
                        if (wIn != null) _widthCtrl.text = _formatInputDim(wIn);
                        if (hIn != null) _heightCtrl.text = _formatInputDim(hIn);
                        if (wbIn != null) {
                          _wheelbaseCtrl.text = _formatInputDim(wbIn);
                        }
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _makeCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Marca *',
                        hintText: 'Ej. Toyota',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _modelCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Modelo *',
                        hintText: 'Ej. Camry',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _yearStartCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Año desde *'),
                      validator: (v) {
                        final y = int.tryParse((v ?? '').trim());
                        if (y == null || y < 1950 || y > 2100) {
                          return 'Año inválido';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _yearEndCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Año hasta'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<BodyStyle>(
                initialValue: _bodyStyle,
                decoration: const InputDecoration(
                  labelText: 'Tipo de carrocería',
                ),
                items: BodyStyle.values
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _bodyStyle = value);
                  }
                },
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _applyBodyStyleDefaults,
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Cargar medidas promedio de esta carrocería'),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _lengthCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(labelText: 'Largo ($dimUnit) *'),
                      validator: (v) =>
                          _parseToInches(v ?? '') == null ? 'Inválido' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _widthCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(labelText: 'Ancho ($dimUnit) *'),
                      validator: (v) =>
                          _parseToInches(v ?? '') == null ? 'Inválido' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _heightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(labelText: 'Alto ($dimUnit) *'),
                      validator: (v) =>
                          _parseToInches(v ?? '') == null ? 'Inválido' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _trimCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Versión / Trim',
                        hintText: 'Ej. SuperCrew 5.5ft',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _wheelbaseCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Distancia ejes ($dimUnit)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notas (opcional)',
                  hintText: 'Ej. Widebody, alerón grande, techo panorámico...',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.save),
                label: Text(
                  isEditing ? 'Guardar cambios' : 'Guardar en base de datos',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
