import 'dart:ui';

import '../dades/corbes.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import '../escenes/llum.dart';

const _microsPerDecima = 100000;

/// El que surt en una escena, el color que hi ha desat, sense la intensitat, i
/// la transició cap a la següent.
typedef PasLlum = ({List<int> finals, Color? color, Transicio transicio});

/// Un punt de la silueta. [x] va de 0 a 1, tot el cicle; [nivell], de 0 a 255.
/// [color] és null si allà no es pot saber. [quiet]: té el valor d'una escena, i
/// no és a mig canviar.
typedef PuntLlum = ({double x, int nivell, Color? color, bool quiet});

/// Què fa un llum durant tot el cicle. Es calcula un sol cop, quan canvien les
/// dades: la ratlla només en llegeix un instant.
class FormaLlum {
  FormaLlum(this.element, this.durades, this.passos) {
    _calcula();
  }

  factory FormaLlum.de(SessioEvo sessio, ElementEvo e) {
    PasLlum? pas(int escena) {
      final id = (element: e.id, escena: escena);
      final v = sessio.valors(id), t = sessio.transicio(id);
      return v == null || t == null
          ? null
          : (finals: v.finals(e), color: colorPle(e, v.valors), transicio: t);
    }

    return FormaLlum(e, sessio.durades, [
      for (var s = 1; s <= sessio.estat.nombreEscenes; s++) pas(s),
    ]);
  }

  final ElementEvo element;

  /// Escena, transició, escena... en dècimes de segon.
  final List<int> durades;

  /// Un per escena; null si encara no s'ha llegit.
  final List<PasLlum?> passos;

  /// La silueta, a trossos: entremig hi ha escenes que encara no s'han llegit.
  final trams = <List<PuntLlum>>[];

  /// De [PuntLlum.x] a [PuntLlum.x], el que encara no s'ha llegit.
  final perLlegir = <(double, double)>[];

  /// No s'encén en tot el cicle.
  bool get mai =>
      perLlegir.isEmpty && trams.every((t) => t.every((p) => p.nivell == 0));

  late final total = durades.fold(0, (a, b) => a + b);

  /// El que surt pel DMX [micros] després de començar el cicle. Amb els
  /// mateixos enters que el firmware. null si encara no s'ha llegit.
  List<int>? finals(int micros) {
    var fase = 0, t = micros.clamp(0, total * _microsPerDecima);
    while (fase + 1 < durades.length && t >= durades[fase] * _microsPerDecima) {
      t -= durades[fase++] * _microsPerDecima;
    }
    final (ara, despres) = _passos(fase);
    if (ara == null || despres == null) return null;
    return fase.isEven
        ? ara.finals
        : _aMitges(
            ara,
            despres,
            t * progresComplet ~/ (durades[fase] * _microsPerDecima),
          );
  }

  /// La llum que fa, de 0 a 255, [decimes] després de començar el cicle.
  int? nivell(int decimes) => switch (finals(decimes * _microsPerDecima)) {
    final f? => element.llum(f),
    null => null,
  };

  (PasLlum?, PasLlum?) _passos(int fase) {
    final ara = passos[fase ~/ 2];
    return (ara, fase.isEven ? ara : passos[(fase ~/ 2 + 1) % passos.length]);
  }

  static List<int> _aMitges(PasLlum de, PasLlum a, int progres) => [
    for (final (i, v) in de.finals.indexed)
      interpola(v, a.finals[i], progres, de.transicio),
  ];

  /// Amb tan poca llum, els arrodoniments canvien massa el color.
  static const _nivellAmbColor = 8;

  /// El que es veu al cercle d'Escenes, però al màxim. Amb massa poca llum per
  /// saber-lo, [desat].
  Color? _color(int nivell, List<int> finals, [Color? desat]) => nivell == 0
      ? null
      : nivell < _nivellAmbColor
      ? desat
      : colorPle(element, finals);

  void _calcula() {
    const mostres = 100;
    var tram = <PuntLlum>[];
    void tanca() {
      if (tram.isNotEmpty) trams.add(tram);
      tram = [];
    }

    var inici = 0;
    for (final (fase, durada) in durades.indexed) {
      double x(num progres) =>
          (inici + durada * progres / progresComplet) / total;
      final (ara, despres) = _passos(fase);
      if (ara == null || despres == null) {
        tanca();
        perLlegir.add((x(0), x(progresComplet)));
      } else {
        void quiet(PasLlum p, num progres) {
          final n = element.llum(p.finals);
          tram.add((
            x: x(progres),
            nivell: n,
            color: _color(n, p.finals, p.color),
            quiet: true,
          ));
        }

        quiet(ara, 0);
        if (fase.isOdd) {
          final tr = ara.transicio;
          final de = tr.inici * (progresComplet ~/ 100);
          final fins = tr.fi * (progresComplet ~/ 100);
          if (tr.corba == Corba.salt || de == fins) {
            quiet(ara, fins);
            quiet(despres, fins);
          } else {
            quiet(ara, de);
            for (var k = 1; k < mostres; k++) {
              final p = de + (fins - de) * k ~/ mostres;
              final f = _aMitges(ara, despres, p);
              final n = element.llum(f);
              tram.add((x: x(p), nivell: n, color: _color(n, f), quiet: false));
            }
            quiet(despres, fins);
          }
        }
        quiet(despres, progresComplet);
      }
      inici += durada;
    }
    tanca();
  }
}
