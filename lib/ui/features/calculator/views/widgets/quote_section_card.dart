import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/vinyl_type.dart';
import 'package:wrap_calc_us/ui/features/calculator/view_models/calculator_view_model.dart';
import 'package:wrap_calc_us/ui/features/calculator/views/widgets/quote_export_sheet.dart';

/// Friendly card inside CalculatorScreen for selecting vinyl finish with visual
/// swatches, viewing material/labor estimate, and opening PDF/WhatsApp export.
class QuoteSectionCard extends StatelessWidget {
  const QuoteSectionCard({
    super.key,
    required this.viewModel,
  });

  final CalculatorViewModel viewModel;

  Color _swatchColor(VinylType type) {
    return switch (type) {
      VinylType.gloss => const Color(0xFFE53935),
      VinylType.matte => const Color(0xFF455A64),
      VinylType.satin => const Color(0xFF90A4AE),
      VinylType.colorShift => const Color(0xFF8E24AA),
      VinylType.chrome => const Color(0xFFCFD8DC),
      VinylType.ppf => const Color(0xFF29B6F6),
    };
  }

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
                Icon(Icons.receipt_long_outlined,
                    size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Estimador de costos por vinilo',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '\$${quote.totalUsd.toStringAsFixed(0)} USD',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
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
                final isSelected = viewModel.vinylType == type;
                return ChoiceChip(
                  avatar: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: _swatchColor(type),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.7),
                        width: 1,
                      ),
                    ),
                  ),
                  label: Text(type.label),
                  selected: isSelected,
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
                    label: 'Vinilo estimado',
                    value: '\$${quote.materialCostUsd.toStringAsFixed(2)}',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CostChip(
                    label: 'Mano de obra',
                    value: quote.laborCostUsd > 0
                        ? '\$${quote.laborCostUsd.toStringAsFixed(2)}'
                        : 'Opcional',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: viewModel.applySuggestedLabor,
                  icon: const Icon(Icons.auto_fix_high, size: 17),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
