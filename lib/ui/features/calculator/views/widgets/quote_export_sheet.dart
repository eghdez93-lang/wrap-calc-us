import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wrap_calc_us/data/services/quote_export_service.dart';
import 'package:wrap_calc_us/domain/models/unit_system.dart';
import 'package:wrap_calc_us/domain/models/vinyl_type.dart';
import 'package:wrap_calc_us/ui/features/calculator/view_models/calculator_view_model.dart';

/// Modal bottom sheet to customize customer/shop quote details, inspect the
/// economic breakdown, save a PDF quote, or send via WhatsApp.
class QuoteExportSheet extends StatefulWidget {
  const QuoteExportSheet({
    super.key,
    required this.viewModel,
    this.exportService = const QuoteExportService(),
  });

  final CalculatorViewModel viewModel;
  final QuoteExportService exportService;

  static Future<void> show(
    BuildContext context, {
    required CalculatorViewModel viewModel,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => QuoteExportSheet(viewModel: viewModel),
    );
  }

  @override
  State<QuoteExportSheet> createState() => _QuoteExportSheetState();
}

class _QuoteExportSheetState extends State<QuoteExportSheet> {
  late final TextEditingController _shopCtrl;
  late final TextEditingController _customerCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _laborCtrl;
  late final TextEditingController _suppliesCtrl;
  late final TextEditingController _taxCtrl;
  late final TextEditingController _notesCtrl;

  bool _isExportingPdf = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    final vm = widget.viewModel;
    _shopCtrl = TextEditingController(text: vm.shopName);
    _customerCtrl = TextEditingController(text: vm.customerName);
    _phoneCtrl = TextEditingController(text: vm.customerPhone);
    _priceCtrl = TextEditingController(
      text: _formatPriceInput(vm.pricePerLinearFtUsd, vm.unitSystem),
    );
    _laborCtrl = TextEditingController(
      text: vm.laborCostUsd > 0 ? vm.laborCostUsd.toStringAsFixed(0) : '',
    );
    _suppliesCtrl = TextEditingController(
      text: vm.suppliesCostUsd > 0 ? vm.suppliesCostUsd.toStringAsFixed(0) : '',
    );
    _taxCtrl = TextEditingController(
      text: vm.taxPercentage > 0
          ? (vm.taxPercentage * 100).toStringAsFixed(1)
          : '',
    );
    _notesCtrl = TextEditingController(text: vm.quoteNotes);
  }

  String _formatPriceInput(double pricePerFt, UnitSystem unit) {
    final value = unit == UnitSystem.imperial
        ? pricePerFt
        : pricePerFt / UnitSystem.metersPerFoot;
    return value.toStringAsFixed(2);
  }

  void _syncToViewModel() {
    final vm = widget.viewModel;
    final parsedPrice =
        double.tryParse(_priceCtrl.text.trim().replaceAll(',', '.'));
    if (parsedPrice != null && parsedPrice >= 0) {
      final perFt = vm.unitSystem == UnitSystem.imperial
          ? parsedPrice
          : parsedPrice * UnitSystem.metersPerFoot;
      vm.setPricePerLinearFtUsd(perFt);
    }

    final labor =
        double.tryParse(_laborCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
    final supplies =
        double.tryParse(_suppliesCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
    final taxPct =
        (double.tryParse(_taxCtrl.text.trim().replaceAll(',', '.')) ?? 0.0) /
            100.0;

    vm.setLaborCostUsd(labor);
    vm.setSuppliesCostUsd(supplies);
    vm.setTaxPercentage(taxPct);
    vm.updateQuoteMetadata(
      shopName: _shopCtrl.text,
      customerName: _customerCtrl.text,
      customerPhone: _phoneCtrl.text,
      quoteNotes: _notesCtrl.text,
    );
  }

  Future<void> _exportPdf() async {
    _syncToViewModel();
    final quote = widget.viewModel.quoteEstimate;
    if (quote == null) return;

    setState(() {
      _isExportingPdf = true;
      _statusMessage = null;
    });

    try {
      final file = await widget.exportService.savePdfToFile(
        quote: quote,
        unitSystem: widget.viewModel.unitSystem,
      );
      if (!mounted) return;
      setState(() {
        _statusMessage = 'PDF guardado en: ${file.path}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Error al generar PDF: $e';
      });
    } finally {
      if (mounted) setState(() => _isExportingPdf = false);
    }
  }

  Future<void> _shareWhatsApp() async {
    _syncToViewModel();
    final quote = widget.viewModel.quoteEstimate;
    if (quote == null) return;

    final uri = widget.exportService.buildWhatsAppUri(
      quote: quote,
      unitSystem: widget.viewModel.unitSystem,
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      final text = widget.exportService.buildWhatsAppMessage(
        quote: quote,
        unitSystem: widget.viewModel.unitSystem,
      );
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'No se pudo abrir WhatsApp en este dispositivo. El presupuesto fue copiado al portapapeles listo para pegar.';
      });
    }
  }

  Future<void> _copyText() async {
    _syncToViewModel();
    final quote = widget.viewModel.quoteEstimate;
    if (quote == null) return;

    final text = widget.exportService.buildWhatsAppMessage(
      quote: quote,
      unitSystem: widget.viewModel.unitSystem,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() {
      _statusMessage = 'Presupuesto copiado al portapapeles.';
    });
  }

  @override
  void dispose() {
    _shopCtrl.dispose();
    _customerCtrl.dispose();
    _phoneCtrl.dispose();
    _priceCtrl.dispose();
    _laborCtrl.dispose();
    _suppliesCtrl.dispose();
    _taxCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final quote = vm.quoteEstimate;
        if (quote == null) return const SizedBox.shrink();

        final unit = vm.unitSystem;
        final priceUnitLabel =
            unit == UnitSystem.imperial ? 'USD / ft lineal' : 'USD / m lineal';

        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Presupuesto PDF / WhatsApp',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: VinylType.values.map((type) {
                    return ChoiceChip(
                      label: Text(type.label),
                      selected: vm.vinylType == type,
                      onSelected: (_) {
                        vm.setVinylType(type);
                        _priceCtrl.text =
                            _formatPriceInput(vm.pricePerLinearFtUsd, unit);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => _syncToViewModel(),
                        decoration: InputDecoration(
                          labelText: 'Precio vinilo ($priceUnitLabel)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _laborCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => _syncToViewModel(),
                        decoration: InputDecoration(
                          labelText: 'Mano de obra (USD)',
                          suffixIcon: IconButton(
                            tooltip: 'Sugerir mano de obra',
                            icon: const Icon(Icons.auto_fix_high, size: 18),
                            onPressed: () {
                              vm.applySuggestedLabor();
                              _laborCtrl.text =
                                  vm.laborCostUsd.toStringAsFixed(0);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _suppliesCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => _syncToViewModel(),
                        decoration: const InputDecoration(
                          labelText: 'Insumos / prep (USD)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _taxCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => _syncToViewModel(),
                        decoration: const InputDecoration(
                          labelText: 'Impuestos (%)',
                          hintText: 'Ej. 7.0',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _shopCtrl,
                  onChanged: (_) => _syncToViewModel(),
                  decoration: const InputDecoration(
                    labelText: 'Nombre del taller / estudio',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customerCtrl,
                        onChanged: (_) => _syncToViewModel(),
                        decoration: const InputDecoration(
                          labelText: 'Cliente (opcional)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        onChanged: (_) => _syncToViewModel(),
                        decoration: const InputDecoration(
                          labelText: 'WhatsApp (ej. +1...)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  onChanged: (_) => _syncToViewModel(),
                  decoration: const InputDecoration(
                    labelText: 'Notas / condiciones',
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Material: \$${quote.materialCostUsd.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            'M. de obra + insumos: \$${(quote.laborCostUsd + quote.suppliesCostUsd).toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'TOTAL USD',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          Text(
                            '\$${quote.totalUsd.toStringAsFixed(2)}',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isExportingPdf ? null : _exportPdf,
                        icon: _isExportingPdf
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.picture_as_pdf),
                        label: const Text('Guardar PDF'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _shareWhatsApp,
                        icon: const Icon(Icons.chat),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _copyText,
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copiar texto del presupuesto'),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _statusMessage!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
