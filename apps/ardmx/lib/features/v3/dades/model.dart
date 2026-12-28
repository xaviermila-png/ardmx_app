/// El que hi ha a l'EVO v3, tal com ell ho explica (V80 a V85). Cap d'aquestes
/// classes no sap res de Bluetooth ni de pantalles.
library;

const maxDispositius = 32;
const maxCanals = 510;

/// Límits en bytes UTF-8, no en lletres.
const maxBytesNomElement = 15;
const maxBytesNomDispositiu = 24;
const maxBytesNomEscena = 24;

/// Un atribut d'un element. [tipus] és una lletra del firmware: I intensitat,
/// R, G, B, W colors, E estroboscopi, X no determinat. [canal] compta des de
/// l'1 dins del dispositiu.
class Atribut {
  const Atribut(this.tipus, this.canal);

  final String tipus;
  final int canal;

  bool get esDeColor => 'RGBW'.contains(tipus);

  @override
  bool operator ==(Object other) =>
      other is Atribut && other.tipus == tipus && other.canal == canal;

  @override
  int get hashCode => Object.hash(tipus, canal);

  @override
  String toString() => '$tipus:$canal';
}

/// Quin element: dispositiu i número d'element dins del dispositiu.
typedef IdElement = ({int dispositiu, int element});

class ElementEvo {
  const ElementEvo({
    required this.id,
    required this.nom,
    required this.atributs,
  });

  final IdElement id;
  final String nom;

  /// Ordenats per canal, com els dona l'EVO.
  final List<Atribut> atributs;

  bool te(String tipus) => atributs.any((a) => a.tipus == tipus);

  /// Té R, G i B però cap canal d'intensitat: l'EVO la calcula ell.
  bool get intensitatVirtual => te('R') && te('G') && te('B') && !te('I');

  @override
  String toString() => '$nom ${atributs.join(' ')}';
}

class DispositiuEvo {
  const DispositiuEvo({
    required this.numero,
    required this.adreca,
    required this.canals,
    required this.model,
    required this.nom,
    this.elements = const [],
  });

  final int numero;
  final int adreca;
  final int canals;

  /// Codi del catàleg.
  final String model;
  final String nom;

  /// Ordenats pel seu primer canal.
  final List<ElementEvo> elements;

  int get ultimCanal => adreca + canals - 1;

  DispositiuEvo ambElements(List<ElementEvo> nous) => DispositiuEvo(
    numero: numero,
    adreca: adreca,
    canals: canals,
    model: model,
    nom: nom,
    elements: List.unmodifiable(
      [...nous]..sort(
        (a, b) => a.atributs.first.canal.compareTo(b.atributs.first.canal),
      ),
    ),
  );
}

/// Els valors d'un element en una escena. [valors] va en el mateix ordre que
/// els atributs de l'element. [intensitat] és la virtual; null si no en té.
class ValorsElement {
  const ValorsElement(this.valors, [this.intensitat]);

  final List<int> valors;
  final int? intensitat;

  /// El que surt pel DMX, amb el mateix arrodoniment que el firmware.
  List<int> finals(ElementEvo element) => [
    for (final (i, a) in element.atributs.indexed)
      a.esDeColor && intensitat != null
          ? (valors[i] * intensitat! + 127) ~/ 255
          : valors[i],
  ];

  ValorsElement amb(CanviValors canvi) => ValorsElement([
    for (final (i, v) in valors.indexed) canvi[i] ?? v,
  ], canvi[clauIntensitatVirtual] ?? intensitat);

  @override
  bool operator ==(Object other) =>
      other is ValorsElement &&
      other.intensitat == intensitat &&
      other.valors.length == valors.length &&
      other.valors.indexed.every((x) => x.$2 == valors[x.$1]);

  @override
  int get hashCode => Object.hash(Object.hashAll(valors), intensitat);

  @override
  String toString() => '$valors${intensitat == null ? '' : ' I:$intensitat'}';
}

/// Un canvi de valors: posició de l'atribut dins de l'element -> valor 0-255.
/// Va per posició i no per lletra perquè un element pot tenir més d'una X.
typedef CanviValors = Map<int, int>;

const clauIntensitatVirtual = -1;

/// Els números són els del firmware (V83).
enum Corba {
  lineal(0),
  salt(1),
  inSuau(2),
  outSuau(3);

  const Corba(this.codi);

  final int codi;
}

class Transicio {
  const Transicio(this.corba, this.inici, this.fi);

  final Corba corba;

  /// Percentatges sencers. Amb [Corba.salt] són iguals.
  final int inici;
  final int fi;

  @override
  bool operator ==(Object other) =>
      other is Transicio &&
      other.corba == corba &&
      other.inici == inici &&
      other.fi == fi;

  @override
  int get hashCode => Object.hash(corba, inici, fi);

  @override
  String toString() => '${corba.name} $inici-$fi';
}

class EscenaEvo {
  const EscenaEvo({
    required this.numero,
    required this.nom,
    required this.durada,
    required this.transicio,
  });

  final int numero;
  final String nom;

  /// Dècimes de segon.
  final int durada;
  final int transicio;

  String get nomVisible => nom.isEmpty ? 'Escena $numero' : nom;
}

/// Número gran i petit del firmware: 3.1.0 és (3, 1).
typedef VersioFirmware = (int, int);

/// Un element en una escena. La transició és la que va cap a la següent.
typedef IdEstat = ({IdElement element, int escena});

class EstatEvo {
  const EstatEvo({
    this.firmware = (3, 0),
    this.pessebre = '',
    this.dispositius = const [],
    this.nombreEscenes = 0,
    this.maxEscenes = 0,
    this.escenes = const {},
    this.valors = const {},
    this.transicions = const {},
  });

  final VersioFirmware firmware;
  final String pessebre;

  /// Ordenats per adreça.
  final List<DispositiuEvo> dispositius;
  final int nombreEscenes;
  final int maxEscenes;

  /// Només les escenes que ja s'han llegit, per número. Vegeu [escenaLlegida].
  final Map<int, EscenaEvo> escenes;
  final Map<IdEstat, ValorsElement> valors;
  final Map<IdEstat, Transicio> transicions;

  /// V87 i V89 són del firmware 3.1.
  bool get teProvaIEscenes =>
      firmware.$1 > 3 || (firmware.$1 == 3 && firmware.$2 >= 1);

  Iterable<ElementEvo> get elements => dispositius.expand((d) => d.elements);

  int get canalsOcupats => dispositius.fold(0, (n, d) => n + d.canals);

  DispositiuEvo? dispositiu(int numero) =>
      dispositius.where((d) => d.numero == numero).firstOrNull;

  ElementEvo? element(IdElement id) =>
      elements.where((e) => e.id == id).firstOrNull;

  /// Ja té tots els valors i transicions del dispositiu en aquesta escena.
  bool dispositiuLlegit(DispositiuEvo d, int escena) => d.elements.every((e) {
    final id = (element: e.id, escena: escena);
    return valors.containsKey(id) && transicions.containsKey(id);
  });

  bool escenaLlegida(int escena) =>
      escenes.containsKey(escena) &&
      dispositius.every((d) => dispositiuLlegit(d, escena));

  /// Posa [d] al lloc del dispositiu [numero], o el treu si és null. Els seus
  /// valors s'hauran de tornar a llegir.
  EstatEvo ambDispositiu(int numero, DispositiuEvo? d) => amb(
    dispositius: [...dispositius.where((x) => x.numero != numero), ?d],
    valors: {...valors}
      ..removeWhere((id, _) => id.element.dispositiu == numero),
    transicions: {...transicions}
      ..removeWhere((id, _) => id.element.dispositiu == numero),
  );

  EstatEvo amb({
    List<DispositiuEvo>? dispositius,
    Map<int, EscenaEvo>? escenes,
    Map<IdEstat, ValorsElement>? valors,
    Map<IdEstat, Transicio>? transicions,
  }) => EstatEvo(
    firmware: firmware,
    pessebre: pessebre,
    dispositius: dispositius == null
        ? this.dispositius
        : List.unmodifiable(
            [...dispositius]..sort((a, b) => a.adreca.compareTo(b.adreca)),
          ),
    nombreEscenes: nombreEscenes,
    maxEscenes: maxEscenes,
    escenes: escenes ?? this.escenes,
    valors: valors ?? this.valors,
    transicions: transicions ?? this.transicions,
  );
}
