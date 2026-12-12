/// Exterior panels / zones that can be wrapped independently or as a full wrap.
enum WrapPanel {
  hood('Capó', 'Sección frontal superior'),
  roof('Techo', 'Panel superior de cabina'),
  trunkOrTailgate('Baúl / Portón', 'Tapa de baúl, hatch o tailgate'),
  frontBumper('Paragolpes delantero', 'Frente completo y labios'),
  rearBumper('Paragolpes trasero', 'Defensa trasera y difusor'),
  doors('Puertas laterales', 'Todas las puertas (izq. y der.)'),
  frontFenders('Guardabarros del.', 'Aletas delanteras (par)'),
  rearQuarterPanels('Paneles traseros', 'Costados traseros / caja (par)'),
  rockersAndPillars('Zócalos y pilares', 'Faldones laterales y pilares A/B/C'),
  sideMirrors('Espejos laterales', 'Carcasas de espejos (par)');

  const WrapPanel(this.label, this.subtitle);

  final String label;
  final String subtitle;

  /// Full exterior wrap (all painted panels).
  static Set<WrapPanel> get fullWrap => Set<WrapPanel>.from(WrapPanel.values);

  /// Full wrap excluding the roof (popular for panoramic glass or two-tone roofs).
  static Set<WrapPanel> get fullWrapNoRoof =>
      WrapPanel.values.where((p) => p != WrapPanel.roof).toSet();

  /// Front-end partial wrap (hood, front bumper, front fenders, mirrors).
  static Set<WrapPanel> get frontEnd => {
        WrapPanel.hood,
        WrapPanel.frontBumper,
        WrapPanel.frontFenders,
        WrapPanel.sideMirrors,
      };

  /// Roof, hood & mirrors accent wrap.
  static Set<WrapPanel> get roofAndHood => {
        WrapPanel.hood,
        WrapPanel.roof,
        WrapPanel.sideMirrors,
      };
}
