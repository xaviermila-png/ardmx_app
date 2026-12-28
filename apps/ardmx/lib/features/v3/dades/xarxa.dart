import 'model.dart';

/// Preguntes sobre els canals i les sortides. Sense missatges ni pantalles.
extension CanalsXarxa on EstatEvo {
  /// El dispositiu que ja ocupa algun d'aquests canals. [excepte] és el que
  /// s'està movent: ell mateix no es trepitja.
  DispositiuEvo? trepitjat(int adreca, int canals, {int? excepte}) =>
      dispositius
          .where(
            (d) =>
                d.numero != excepte &&
                adreca <= d.ultimCanal &&
                d.adreca <= adreca + canals - 1,
          )
          .firstOrNull;

  /// La primera adreça amb prou canals lliures seguits, o null.
  int? primeraAdreca(int canals) {
    var a = 1;
    while (a + canals - 1 <= maxCanals) {
      final d = trepitjat(a, canals);
      if (d == null) return a;
      a = d.ultimCanal + 1;
    }
    return null;
  }

  int? get primerNumeroLliure {
    for (var n = 1; n <= maxDispositius; n++) {
      if (dispositiu(n) == null) return n;
    }
    return null;
  }
}

int ultimaAdreca(int canals) => maxCanals - canals + 1;

enum FormaSortida {
  tira,
  llums,

  /// Una feina tallada: falten elements, però es pot acabar.
  aMitges,

  /// Hi ha un element que també agafa canals d'una altra sortida.
  altra,
}

/// Una sortida de 3 canals d'un descodificador.
class Sortida {
  Sortida(DispositiuEvo d, this.numero)
    : elements = [
        for (final e in d.elements)
          if (e.atributs.any((a) => (a.canal - 1) ~/ 3 == numero - 1)) e,
      ];

  static List<Sortida> de(DispositiuEvo d) => [
    for (var i = 1; i <= d.canals ~/ 3; i++) Sortida(d, i),
  ];

  /// Des de l'1.
  final int numero;

  /// Per canal.
  final List<ElementEvo> elements;

  int get primerCanal => numero * 3 - 2;
  List<int> get canals => [primerCanal, primerCanal + 1, primerCanal + 2];

  List<Atribut> get atributsTira => [
    for (final (i, t) in ['R', 'G', 'B'].indexed) Atribut(t, primerCanal + i),
  ];

  static bool _esLlum(ElementEvo e) =>
      e.atributs.length == 1 && e.atributs.single.tipus == 'I';

  FormaSortida get forma {
    if (elements.any((e) => e.atributs.any((a) => !canals.contains(a.canal)))) {
      return FormaSortida.altra;
    }
    if (elements.length == 1 &&
        elements.single.atributs.length == 3 &&
        elements.single.intensitatVirtual) {
      return FormaSortida.tira;
    }
    return perSeparar.isEmpty ? FormaSortida.llums : FormaSortida.aMitges;
  }

  /// Canals que encara no són un llum sol.
  List<int> get perSeparar => [
    for (final c in canals)
      if (!elements.any((e) => _esLlum(e) && e.atributs.single.canal == c)) c,
  ];

  /// Els noms que es perdran en separar.
  List<String> get nomsSiSepara => [
    for (final e in elements)
      if (!_esLlum(e)) e.nom,
  ];

  List<String> get nomsSiAjunta => [for (final e in elements) e.nom];
}
