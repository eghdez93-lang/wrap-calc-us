import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/vinyl_type.dart';
import 'package:wrap_calc_us/ui/features/calculator/view_models/calculator_view_model.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/widgets/quote_export_sheet.dart';

/// Inline card inside CalculatorScreen for selecting vinyl finish/type,
/// previewing material + labor costs, and opening the PDF/WhatsApp quote sheet.
class QuoteSectionCard extends StatelessWidget {
  const QuoteSectionCard({
    super.key,
    required this.viewModel,
  });

  final CalculatorViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final quote = viewModel.quoteEstimate;
    if (quote == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Estimador de costos por vinilo',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  '\$${quote.totalUsd.toStringAsFixed(2)} USD',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: VinylType.values.map((type) {
                return ChoiceChip(
                  label: Text(type.label),
                  selected: viewModel.vinylType == type,
                  onSelected: (_) => viewModel.setVinylType(type),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Text(
              '${viewModel.vinylType.subtitle} • Ref. \$${viewModel.pricePerLinearFtUsd.toStringAsFixed(2)}/ft lineal',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _CostChip(
                    label: 'Material',
                    value: '\$${quote.materialCostUsd.toStringAsFixed(2)}',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CostChip(
                    label: 'Mano de obra',
                    value: quote.laborCostUsd > 0
                        ? '\$${quote.laborCostUsd.toStringAsFixed(2)}'
                        : 'Sin incluir',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: viewModel.applySuggestedLabor,
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Sugerir M.O.'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => QuoteExportSheet.show(
                      context,
                      viewModel: viewModel,
                    ),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Presupuesto PDF / WhatsApp'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CostChip extends StatelessWidget {
  const _CostChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
