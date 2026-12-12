import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/wrap_panel.dart';

/// Stylized top-down vehicle blueprint that visually highlights selected
/// wrapping zones in real time.
class VehicleBlueprintCard extends StatelessWidget {
  const VehicleBlueprintCard({
    super.key,
    required this.selectedPanels,
    required this.coverageRatio,
    required this.onTogglePanel,
  });

  final Set<WrapPanel> selectedPanels;
  final double coverageRatio;
  final ValueChanged<WrapPanel> onTogglePanel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = (coverageRatio * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Mapa de zonas a wrapear',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$pct% cobertura exterior',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              child: CustomPaint(
                painter: _TopDownCarPainter(
                  selectedPanels: selectedPanels,
                  activeColor: theme.colorScheme.primary,
                  inactiveColor: theme.colorScheme.surfaceContainerHighest,
                  strokeColor: theme.colorScheme.outline,
                  glassColor: theme.colorScheme.onSurface.withValues(alpha: 0.14),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Frente ←  •  Activa o desactiva paneles abajo para wrap completo o parcial',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopDownCarPainter extends CustomPainter {
  _TopDownCarPainter({
    required this.selectedPanels,
    required this.activeColor,
    required this.inactiveColor,
    required this.strokeColor,
    required this.glassColor,
  });

  final Set<WrapPanel> selectedPanels;
  final Color activeColor;
  final Color inactiveColor;
  final Color strokeColor;
  final Color glassColor;

  Paint _fillFor(WrapPanel panel) {
    final isSelected = selectedPanels.contains(panel);
    return Paint()
      ..style = PaintingStyle.fill
      ..color = isSelected ? activeColor.withValues(alpha: 0.85) : inactiveColor;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final carW = (w * 0.86).clamp(180.0, 320.0);
    final carH = (h * 0.72).clamp(86.0, 114.0);
    final left = (w - carW) / 2;
    final top = (h - carH) / 2;

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = strokeColor;

    final glassPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = glassColor;

    void drawPanelRect(RRect rrect, WrapPanel panel) {
      canvas.drawRRect(rrect, _fillFor(panel));
      canvas.drawRRect(rrect, stroke);
    }

    // Outer rockers / sills base
    final rockersRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.08, top, carW * 0.84, carH),
      const Radius.circular(24),
    );
    drawPanelRect(rockersRect, WrapPanel.rockersAndPillars);

    // Front bumper (left side)
    final frontBumper = RRect.fromRectAndCorners(
      Rect.fromLTWH(left, top + carH * 0.10, carW * 0.09, carH * 0.80),
      topLeft: const Radius.circular(26),
      bottomLeft: const Radius.circular(26),
    );
    drawPanelRect(frontBumper, WrapPanel.frontBumper);

    // Rear bumper (right side)
    final rearBumper = RRect.fromRectAndCorners(
      Rect.fromLTWH(
        left + carW * 0.91,
        top + carH * 0.10,
        carW * 0.09,
        carH * 0.80,
      ),
      topRight: const Radius.circular(22),
      bottomRight: const Radius.circular(22),
    );
    drawPanelRect(rearBumper, WrapPanel.rearBumper);

    // Front fenders (top & bottom edges near front)
    final fenderTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.09, top + 3, carW * 0.22, carH * 0.16),
      const Radius.circular(6),
    );
    final fenderBottom = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.09,
        top + carH * 0.84 - 3,
        carW * 0.22,
        carH * 0.16,
      ),
      const Radius.circular(6),
    );
    drawPanelRect(fenderTop, WrapPanel.frontFenders);
    drawPanelRect(fenderBottom, WrapPanel.frontFenders);

    // Doors (middle top & bottom sides)
    final doorTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.32, top + 3, carW * 0.37, carH * 0.16),
      const Radius.circular(5),
    );
    final doorBottom = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.32,
        top + carH * 0.84 - 3,
        carW * 0.37,
        carH * 0.16,
      ),
      const Radius.circular(5),
    );
    drawPanelRect(doorTop, WrapPanel.doors);
    drawPanelRect(doorBottom, WrapPanel.doors);

    // Rear quarter panels
    final quarterTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.70, top + 3, carW * 0.21, carH * 0.16),
      const Radius.circular(6),
    );
    final quarterBottom = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.70,
        top + carH * 0.84 - 3,
        carW * 0.21,
        carH * 0.16,
      ),
      const Radius.circular(6),
    );
    drawPanelRect(quarterTop, WrapPanel.rearQuarterPanels);
    drawPanelRect(quarterBottom, WrapPanel.rearQuarterPanels);

    // Hood
    final hood = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.10,
        top + carH * 0.20,
        carW * 0.22,
        carH * 0.60,
      ),
      const Radius.circular(10),
    );
    drawPanelRect(hood, WrapPanel.hood);

    // Front windshield (non-wrapped glass)
    final windshield = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.33,
        top + carH * 0.21,
        carW * 0.09,
        carH * 0.58,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(windshield, glassPaint);
    canvas.drawRRect(windshield, stroke);

    // Roof
    final roof = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.43,
        top + carH * 0.21,
        carW * 0.25,
        carH * 0.58,
      ),
      const Radius.circular(8),
    );
    drawPanelRect(roof, WrapPanel.roof);

    // Rear glass
    final rearGlass = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.69,
        top + carH * 0.22,
        carW * 0.08,
        carH * 0.56,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(rearGlass, glassPaint);
    canvas.drawRRect(rearGlass, stroke);

    // Trunk / Tailgate
    final trunk = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.78,
        top + carH * 0.20,
        carW * 0.12,
        carH * 0.60,
      ),
      const Radius.circular(8),
    );
    drawPanelRect(trunk, WrapPanel.trunkOrTailgate);

    // Side mirrors
    final mirrorTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.33, top - 9, carW * 0.055, 10),
      const Radius.circular(4),
    );
    final mirrorBottom = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.33, top + carH - 1, carW * 0.055, 10),
      const Radius.circular(4),
    );
    drawPanelRect(mirrorTop, WrapPanel.sideMirrors);
    drawPanelRect(mirrorBottom, WrapPanel.sideMirrors);
  }

  @override
  bool shouldRepaint(covariant _TopDownCarPainter oldDelegate) {
    return oldDelegate.selectedPanels != selectedPanels ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
