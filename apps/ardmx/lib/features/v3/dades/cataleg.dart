import 'model.dart';

/// Un aparell que l'app sap afegir. Els altres models es veuen, però no se'ls
/// ofereix el que l'app no en pot saber (per exemple, «Prova»).
class ModelAparell {
  const ModelAparell({
    required this.codi,
    required this.nom,
    required this.nomCurt,
    required this.canals,
    required this.elements,
    this.perSortides = false,
    this.ambDip = false,
    this.valorsInicials,
  });

  /// El que es desa a l'EVO (V80).
  final String codi;
  final String nom;
  final String nomCurt;
  final int canals;

  /// Atributs de cada element que es crea en afegir-lo.
  final List<List<Atribut>> elements;

  /// Sortides de 3 canals que poden ser una tira RGB o 3 llums.
  final bool perSortides;

  /// L'adreça es posa amb interruptors DIP, i l'app els dibuixa.
  final bool ambDip;

  /// Valors de tots els canals que cal posar a totes les escenes en afegir-lo.
  final List<int>? valorsInicials;

  /// «Prova» fa pampallugues. Compte: en relés, motors i màquines de fum no
  /// s'ha de fer servir mai; quan s'afegeixin al catàleg, caldrà una altra
  /// prova per a ells.
  bool get admetProva => true;
}

const _rgb = [Atribut('R', 1), Atribut('G', 2), Atribut('B', 3)];

const descodificador12 = ModelAparell(
  codi: 'descodificador-generic-12',
  nom: 'Descodificador de 12 canals',
  nomCurt: 'Descodificador',
  canals: 12,
  elements: [
    _rgb,
    [Atribut('R', 4), Atribut('G', 5), Atribut('B', 6)],
    [Atribut('R', 7), Atribut('G', 8), Atribut('B', 9)],
    [Atribut('R', 10), Atribut('G', 11), Atribut('B', 12)],
  ],
  perSortides: true,
  ambDip: true,
);

const focusRgbw4 = ModelAparell(
  codi: 'focus-generic-rgbw-4',
  nom: 'Focus RGBW, en mode de 4 canals',
  nomCurt: 'Focus RGBW',
  canals: 4,
  elements: [
    [..._rgb, Atribut('W', 4)],
  ],
);

const focusRgbw8 = ModelAparell(
  codi: 'focus-generic-rgbw-8',
  nom: 'Focus RGBW, en mode de 8 canals',
  nomCurt: 'Focus RGBW',
  canals: 8,
  elements: [
    [
      Atribut('I', 1),
      Atribut('R', 2),
      Atribut('G', 3),
      Atribut('B', 4),
      Atribut('W', 5),
      Atribut('E', 6),
      Atribut('X', 7),
      Atribut('X', 8),
    ],
  ],
  // Sense intensitat, el llum no s'encendria amb cap color.
  valorsInicials: [255, 0, 0, 0, 0, 0, 0, 0],
);

const focusRgb3 = ModelAparell(
  codi: 'focus-generic-rgb-3',
  nom: 'Focus RGB de 3 canals',
  nomCurt: 'Focus RGB',
  canals: 3,
  elements: [_rgb],
);

const cataleg = [descodificador12, focusRgbw4, focusRgbw8, focusRgb3];

extension NomElement on ElementEvo {
  String get nomVisible => nom.isEmpty ? 'Llum ${id.element}' : nom;
}

extension ModelDelDispositiu on DispositiuEvo {
  /// null si l'app no coneix l'aparell, o si a l'EVO té una altra mida.
  ModelAparell? get aparell =>
      cataleg.where((m) => m.codi == model && m.canals == canals).firstOrNull;

  String get nomVisible => nom.isEmpty ? 'Dispositiu $numero' : nom;

  String get tipus =>
      aparell?.nom ??
      (canals == 1 ? 'Aparell d’1 canal' : 'Aparell de $canals canals');

  String get tipusCurt => aparell?.nomCurt ?? tipus;
}
