import 'package:material_ui/material_ui.dart';
import 'package:wrap_calc_us/domain/models/wrap_panel.dart';

/// Interactive top-down vehicle blueprint where tapping any exterior zone
/// directly toggles that [WrapPanel] on or off.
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
    final scheme = theme.colorScheme;
    final pct = (coverageRatio * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.touch_app_outlined, size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Mapa de zonas a wrapear',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$pct% cobertura exterior',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 162,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);
                  final layout = _CarZoneLayout(size);
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) {
                      final hit = layout.hitTest(details.localPosition);
                      if (hit != null) {
                        onTogglePanel(hit);
                      }
                    },
                    child: CustomPaint(
                      size: size,
                      painter: _TopDownCarPainter(
                        layout: layout,
                        selectedPanels: selectedPanels,
                        activeColor: scheme.primary,
                        inactiveColor: scheme.surfaceContainerHighest,
                        strokeColor: scheme.outline.withValues(alpha: 0.7),
                        glassColor: scheme.onSurface.withValues(alpha: 0.14),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '← FRENTE',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LegendDot(color: scheme.primary, label: 'Cubierto'),
                    const SizedBox(width: 10),
                    _LegendDot(
                      color: scheme.surfaceContainerHighest,
                      label: 'Libre',
                    ),
                  ],
                ),
                Text(
                  'ATRÁS →',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Toca cualquier parte del auto para incluirla o quitarla',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.4),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

/// Shared geometry for painting and hit-testing each top-down car panel.
class _CarZoneLayout {
  _CarZoneLayout(Size size) {
    final w = size.width;
    final h = size.height;
    final carW = (w * 0.88).clamp(180.0, 340.0);
    final carH = (h * 0.72).clamp(90.0, 120.0);
    final left = (w - carW) / 2;
    final top = (h - carH) / 2;

    rockers = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.08, top, carW * 0.84, carH),
      const Radius.circular(24),
    );
    frontBumper = RRect.fromRectAndCorners(
      Rect.fromLTWH(left, top + carH * 0.10, carW * 0.095, carH * 0.80),
      topLeft: const Radius.circular(26),
      bottomLeft: const Radius.circular(26),
    );
    rearBumper = RRect.fromRectAndCorners(
      Rect.fromLTWH(
        left + carW * 0.905,
        top + carH * 0.10,
        carW * 0.095,
        carH * 0.80,
      ),
      topRight: const Radius.circular(22),
      bottomRight: const Radius.circular(22),
    );
    fenderTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.095, top + 3, carW * 0.22, carH * 0.17),
      const Radius.circular(6),
    );
    fenderBottom = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.095,
        top + carH * 0.83 - 3,
        carW * 0.22,
        carH * 0.17,
      ),
      const Radius.circular(6),
    );
    doorTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.325, top + 3, carW * 0.365, carH * 0.17),
      const Radius.circular(5),
    );
    doorBottom = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.325,
        top + carH * 0.83 - 3,
        carW * 0.365,
        carH * 0.17,
      ),
      const Radius.circular(5),
    );
    quarterTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.70, top + 3, carW * 0.205, carH * 0.17),
      const Radius.circular(6),
    );
    quarterBottom = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.70,
        top + carH * 0.83 - 3,
        carW * 0.205,
        carH * 0.17,
      ),
      const Radius.circular(6),
    );
    hood = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.105,
        top + carH * 0.21,
        carW * 0.215,
        carH * 0.58,
      ),
      const Radius.circular(10),
    );
    windshield = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.33,
        top + carH * 0.215,
        carW * 0.09,
        carH * 0.57,
      ),
      const Radius.circular(6),
    );
    roof = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.43,
        top + carH * 0.215,
        carW * 0.25,
        carH * 0.57,
      ),
      const Radius.circular(8),
    );
    rearGlass = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.69,
        top + carH * 0.225,
        carW * 0.08,
        carH * 0.55,
      ),
      const Radius.circular(6),
    );
    trunk = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        left + carW * 0.78,
        top + carH * 0.21,
        carW * 0.12,
        carH * 0.58,
      ),
      const Radius.circular(8),
    );
    mirrorTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.33, top - 11, carW * 0.06, 12),
      const Radius.circular(4),
    );
    mirrorBottom = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + carW * 0.33, top + carH - 1, carW * 0.06, 12),
      const Radius.circular(4),
    );
  }

  late final RRect rockers;
  late final RRect frontBumper;
  late final RRect rearBumper;
  late final RRect fenderTop;
  late final RRect fenderBottom;
  late final RRect doorTop;
  late final RRect doorBottom;
  late final RRect quarterTop;
  late final RRect quarterBottom;
  late final RRect hood;
  late final RRect windshield;
  late final RRect roof;
  late final RRect rearGlass;
  late final RRect trunk;
  late final RRect mirrorTop;
  late final RRect mirrorBottom;

  /// Returns the most specific panel tapped at [point], prioritizing smaller
  /// foreground zones over the outer chassis sill.
  WrapPanel? hitTest(Offset point) {
    // Give mirrors a slightly generous touch target.
    if (mirrorTop.outerRect.inflate(6).contains(point) ||
        mirrorBottom.outerRect.inflate(6).contains(point)) {
      return WrapPanel.sideMirrors;
    }
    if (hood.outerRect.contains(point)) return WrapPanel.hood;
    if (roof.outerRect.contains(point)) return WrapPanel.roof;
    if (trunk.outerRect.contains(point)) return WrapPanel.trunkOrTailgate;
    if (frontBumper.outerRect.inflate(4).contains(point)) {
      return WrapPanel.frontBumper;
    }
    if (rearBumper.outerRect.inflate(4).contains(point)) {
      return WrapPanel.rearBumper;
    }
    if (fenderTop.outerRect.inflate(3).contains(point) ||
        fenderBottom.outerRect.inflate(3).contains(point)) {
      return WrapPanel.frontFenders;
    }
    if (doorTop.outerRect.inflate(3).contains(point) ||
        doorBottom.outerRect.inflate(3).contains(point)) {
      return WrapPanel.doors;
    }
    if (quarterTop.outerRect.inflate(3).contains(point) ||
        quarterBottom.outerRect.inflate(3).contains(point)) {
      return WrapPanel.rearQuarterPanels;
    }
    if (windshield.outerRect.contains(point) ||
        rearGlass.outerRect.contains(point)) {
      return null;
    }
    if (rockers.outerRect.contains(point)) return WrapPanel.rockersAndPillars;
    return null;
  }
}

class _TopDownCarPainter extends CustomPainter {
  _TopDownCarPainter({
    required this.layout,
    required this.selectedPanels,
    required this.activeColor,
    required this.inactiveColor,
    required this.strokeColor,
    required this.glassColor,
  });

  final _CarZoneLayout layout;
  final Set<WrapPanel> selectedPanels;
  final Color activeColor;
  final Color inactiveColor;
  final Color strokeColor;
  final Color glassColor;

  Paint _fillFor(WrapPanel panel) {
    final isSelected = selectedPanels.contains(panel);
    return Paint()
      ..style = PaintingStyle.fill
      ..color = isSelected ? activeColor.withValues(alpha: 0.88) : inactiveColor;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = strokeColor;

    final glassPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = glassColor;

    void drawPanel(RRect rrect, WrapPanel panel) {
      canvas.drawRRect(rrect, _fillFor(panel));
      canvas.drawRRect(rrect, stroke);
    }

    drawPanel(layout.rockers, WrapPanel.rockersAndPillars);
    drawPanel(layout.frontBumper, WrapPanel.frontBumper);
    drawPanel(layout.rearBumper, WrapPanel.rearBumper);
    drawPanel(layout.fenderTop, WrapPanel.frontFenders);
    drawPanel(layout.fenderBottom, WrapPanel.frontFenders);
    drawPanel(layout.doorTop, WrapPanel.doors);
    drawPanel(layout.doorBottom, WrapPanel.doors);
    drawPanel(layout.quarterTop, WrapPanel.rearQuarterPanels);
    drawPanel(layout.quarterBottom, WrapPanel.rearQuarterPanels);
    drawPanel(layout.hood, WrapPanel.hood);
    drawPanel(layout.roof, WrapPanel.roof);
    drawPanel(layout.trunk, WrapPanel.trunkOrTailgate);
    drawPanel(layout.mirrorTop, WrapPanel.sideMirrors);
    drawPanel(layout.mirrorBottom, WrapPanel.sideMirrors);

    canvas.drawRRect(layout.windshield, glassPaint);
    canvas.drawRRect(layout.windshield, stroke);
    canvas.drawRRect(layout.rearGlass, glassPaint);
    canvas.drawRRect(layout.rearGlass, stroke);
  }

  @override
  bool shouldRepaint(covariant _TopDownCarPainter oldDelegate) {
    return oldDelegate.selectedPanels != selectedPanels ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
