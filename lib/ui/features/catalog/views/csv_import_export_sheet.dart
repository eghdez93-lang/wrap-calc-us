import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/data/services/csv_vehicle_service.dart';
import 'package:wrap_calc_us/ui/features/catalog/view_models/catalog_view_model.dart';

/// Modal bottom sheet for bulk-importing vehicles via CSV or exporting the
/// local SQLite database to CSV.
class CsvImportExportSheet extends StatefulWidget {
  const CsvImportExportSheet({
    super.key,
    required this.viewModel,
  });

  final CatalogViewModel viewModel;

  static Future<void> show(
    BuildContext context, {
    required CatalogViewModel viewModel,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => CsvImportExportSheet(viewModel: viewModel),
    );
  }

  @override
  State<CsvImportExportSheet> createState() => _CsvImportExportSheetState();
}

class _CsvImportExportSheetState extends State<CsvImportExportSheet> {
  final _csvCtrl = TextEditingController();
  bool _isBusy = false;
  String? _statusMessage;
  List<String> _errors = const [];

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  Future<void> _importCsv() async {
    setState(() {
      _isBusy = true;
      _statusMessage = null;
      _errors = const [];
    });

    try {
      final summary = await widget.viewModel.importCsv(_csvCtrl.text);
      setState(() {
        _statusMessage =
            'Se importaron/actualizaron ${summary.insertedOrUpdated} vehículos en SQLite.';
        _errors = summary.errors;
      });
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _exportAndCopy() async {
    setState(() => _isBusy = true);
    try {
      final csv = await widget.viewModel.exportCsv();
      await Clipboard.setData(ClipboardData(text: csv));
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Catálogo exportado (${widget.viewModel.totalCount} vehículos) y copiado al portapapeles.';
        _errors = const [];
      });
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Importar / Exportar CSV',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pega filas CSV con columnas en pulgadas (length_in, width_in, height_in) o milímetros (length_mm, width_mm, height_mm).',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    _csvCtrl.text = CsvVehicleService.sampleTemplate.trim();
                  },
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: const Text('Cargar ejemplo'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _isBusy ? null : _exportAndCopy,
                  icon: const Icon(Icons.copy_all, size: 18),
                  label: const Text('Exportar catálogo'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _csvCtrl,
              maxLines: 8,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              decoration: const InputDecoration(
                hintText:
                    'make,model,year_start,year_end,trim,body_style,length_in,width_in,height_in',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _isBusy ? null : _importCsv,
              icon: _isBusy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file),
              label: const Text('Importar a SQLite'),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
                ),
              ),
            ],
            if (_errors.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _errors
                      .map(
                        (err) => Text(
                          '• $err',
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                            fontSize: 12,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
