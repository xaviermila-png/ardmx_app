/// El que hi ha a l'EVO v3, tal com ell ho explica (V80 a V85). Cap d'aquestes
/// classes no sap res de Bluetooth ni de pantalles.
library;

import 'dart:math';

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
  bool get intensitatVirtual => teRgb && !te('I');

  bool get teRgb => te('R') && te('G') && te('B');

  int posicio(String tipus) => atributs.indexWhere((a) => a.tipus == tipus);

  /// La clau de [CanviValors] que fa més o menys llum: el canal d'intensitat
  /// si en té, o la virtual. null si no té ni l'un ni l'altra.
  int? get clauIntensitat => te('I')
      ? posicio('I')
      : intensitatVirtual
      ? clauIntensitatVirtual
      : null;

  /// El canvi que el deixa sense llum. No toca el color si no cal.
  CanviValors get apagat => {
    if (clauIntensitat case final i?)
      i: 0
    else
      for (final (i, a) in atributs.indexed)
        if (a.esDeColor) i: 0,
    for (final (i, a) in atributs.indexed)
      if (a.tipus == 'E') i: 0,
  };

  /// La llum que fan uns valors finals, de 0 a 255.
  int llum(List<int> finals) {
    int? color, intensitat;
    for (final (i, a) in atributs.indexed) {
      if (a.tipus == 'I') intensitat = finals[i];
      if (a.esDeColor) color = max(color ?? 0, finals[i]);
    }
    if (color == null) return intensitat ?? 0;
    return intensitat == null ? color : color * intensitat ~/ 255;
  }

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

  /// Tots, en forma de canvi: per copiar-los.
  CanviValors get tots => {
    for (final (i, v) in valors.indexed) i: v,
    clauIntensitatVirtual: ?intensitat,
  };

  /// El d'una clau de [CanviValors].
  int de(int clau) =>
      clau == clauIntensitatVirtual ? intensitat! : valors[clau];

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

  /// Amb el número, per triar-la: «2 Capvespre».
  String get etiqueta => nom.isEmpty ? nomVisible : '$numero $nom';

  EscenaEvo ambNom(String nom) =>
      EscenaEvo(numero: numero, nom: nom, durada: durada, transicio: transicio);

  EscenaEvo ambDurades({int? durada, int? transicio}) => EscenaEvo(
    numero: numero,
    nom: nom,
    durada: durada ?? this.durada,
    transicio: transicio ?? this.transicio,
  );
}

/// El cicle més llarg que accepta l'EVO, en dècimes de segon: 70 minuts.
const maxCicle = 42000;

/// Les escenes que té un EVO v3, i les que hi ha en un fitxer.
const maxEscenesFitxer = 8;

/// Volum i cançons del reproductor.
const maxVolum = 30, maxCanco = 4;

/// Límits dels textos, en bytes menys el nom Bluetooth, que no té accents.
const maxBytesPessebre = 96, maxBytesDescripcio = 384, maxNomBluetooth = 15;

/// Quants sons i canals programats hi caben (V77).
const maxSons = 10;

/// Un so, o un canal amb un valor fix, a un moment del cicle (V77). Temps en
/// segons. L'app encara no els deixa canviar: només els copia.
class SoProgramat {
  const SoProgramat({
    required this.numero,
    required this.moment,
    required this.durada,
    required this.pista,
    required this.canal,
    required this.valor,
  });

  /// De 0 a [maxSons] - 1.
  final int numero;
  final int moment, durada;

  /// 0: sense so, o sense canal.
  final int pista, canal;
  final int valor;

  bool get buit => pista == 0 && canal == 0;
}

/// Què fa ara (V88). Els números són els del firmware.
enum MarxaCicle { aturat, engegat, pausa, esperaPolsador }

/// Què ha de fer el pessebre, i què farà quan li torni el corrent. És el que
/// hi ha desat. Els números són els del firmware.
enum QueHaDeFer { noTriat, automatic, polsador, escenaFixa }

/// La resposta de V88. Els temps, en dècimes de segon.
class EstatCicle {
  const EstatCicle({
    this.marxa = MarxaCicle.aturat,
    this.fase = 0,
    this.tempsFase = 0,
    this.tempsCicle = 0,
    this.total = 0,
    this.desat = QueHaDeFer.noTriat,
    this.escenaFixa = 0,
    this.configurant = 0,
  });

  final MarxaCicle marxa;

  /// 1 escena 1, 2 transició de l'1 a la 2, 3 escena 2... 0 si no va.
  final int fase;
  final int tempsFase, tempsCicle, total;
  final QueHaDeFer desat;

  /// 0 si [desat] no és una escena fixa.
  final int escenaFixa;

  /// L'escena que s'està configurant (V85), o 0.
  final int configurant;

  bool get girant => marxa == MarxaCicle.engegat || marxa == MarxaCicle.pausa;

  /// L'escena que ensenya si el cicle no va.
  int get escena => configurant > 0
      ? configurant
      : escenaFixa > 0
      ? escenaFixa
      : 1;

  /// L'escena que es veu, o d'on ve la transició si el cicle va.
  int get escenaAra => girant && fase > 0 ? (fase + 1) ~/ 2 : escena;

  /// Com queda quan es comença a configurar una escena.
  EstatCicle ambConfigurant(int escena) => EstatCicle(
    total: total,
    desat: desat,
    escenaFixa: escenaFixa,
    configurant: escena,
  );
}

/// Un element en una escena. La transició és la que va cap a la següent.
typedef IdEstat = ({IdElement element, int escena});

class EstatEvo {
  const EstatEvo({
    this.pessebre = '',
    this.dispositius = const [],
    this.nombreEscenes = 0,
    this.maxEscenes = 0,
    this.escenes = const {},
    this.valors = const {},
    this.transicions = const {},
  });

  final String pessebre;

  /// Ordenats per adreça.
  final List<DispositiuEvo> dispositius;
  final int nombreEscenes;
  final int maxEscenes;

  /// Només les escenes que ja s'han llegit, per número. Vegeu [escenaLlegida].
  final Map<int, EscenaEvo> escenes;
  final Map<IdEstat, ValorsElement> valors;
  final Map<IdEstat, Transicio> transicions;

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

  /// Un altre nombre d'escenes. El que se sabia de les [tocades], i de les que
  /// ja no hi són, s'haurà de tornar a llegir.
  EstatEvo ambNombreEscenes(int nombre, Set<int> tocades) {
    bool val(int s) => s <= nombre && !tocades.contains(s);
    return amb(
      nombreEscenes: nombre,
      escenes: {...escenes}..removeWhere((s, _) => !val(s)),
      valors: {...valors}..removeWhere((id, _) => !val(id.escena)),
      transicions: {...transicions}..removeWhere((id, _) => !val(id.escena)),
    );
  }

  EstatEvo amb({
    String? pessebre,
    int? nombreEscenes,
    List<DispositiuEvo>? dispositius,
    Map<int, EscenaEvo>? escenes,
    Map<IdEstat, ValorsElement>? valors,
    Map<IdEstat, Transicio>? transicions,
  }) => EstatEvo(
    pessebre: pessebre ?? this.pessebre,
    dispositius: dispositius == null
        ? this.dispositius
        : List.unmodifiable(
            [...dispositius]..sort((a, b) => a.adreca.compareTo(b.adreca)),
          ),
    nombreEscenes: nombreEscenes ?? this.nombreEscenes,
    maxEscenes: maxEscenes,
    escenes: escenes ?? this.escenes,
    valors: valors ?? this.valors,
    transicions: transicions ?? this.transicions,
  );
}
