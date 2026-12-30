import 'dart:math';

import 'package:flutter/material.dart';

import '../comu/colors.dart';
import '../dades/model.dart';

/// Un llum d'un sol canal no diu de quin color és: es pinta càlid.
const _calid = [255, 206, 130];

/// El color que es veu amb uns valors finals (els que surten pel DMX).
Color colorQueSurt(ElementEvo e, List<int> finals) {
  int de(String tipus) => e.te(tipus) ? finals[e.posicio(tipus)] : 0;
  if (!e.atributs.any((a) => a.tipus == 'I' || a.esDeColor)) {
    return ColorsV3.senseLlum;
  }
  final ambColor = e.atributs.any((a) => a.esDeColor);
  final rgb = ambColor
      ? [
          // El blanc aclareix el color, però menys que un canal sencer.
          for (final t in ['R', 'G', 'B'])
            min(255, de(t) + (e.teRgb ? .6 : 1) * de('W')),
        ]
      : _calid;
  final i = e.te('I') ? de('I') / 255 : 1;
  final [r, g, b] = [for (final c in rgb) (c * i).round()];
  return Color.fromARGB(255, r, g, b);
}

/// To (0-360) i saturació (0-1): el que tria la roda. La foscor no hi és mai.
typedef ToSaturacio = ({double to, double saturacio});

/// Els canals R, G i B d'un to, sempre amb el més alt a 255.
List<int> canalsDe(ToSaturacio c) {
  int f(int n) {
    final k = (n + c.to / 60) % 6;
    return (255 * (1 - c.saturacio * max(0, min(min(k, 4 - k), 1)))).round();
  }

  return [f(5), f(3), f(1)];
}

/// null si tots tres són 0: encara no hi ha cap color triat.
ToSaturacio? toDe(int r, int g, int b) {
  final maxim = max(r, max(g, b));
  if (maxim == 0) return null;
  final c = HSVColor.fromColor(Color.fromARGB(255, r, g, b));
  return (to: c.hue, saturacio: c.saturation);
}

/// De 0-255 a tant per cent, i al revés. Un tant per cent sempre torna igual.
int percent(int valor) => (valor * 100 / 255).round();
int dePercent(num percent) => (percent * 255 / 100).round();

/// Com [textDurada], però curt: «6,5 s», «1:20», «1:06,5».
String textDuradaCurta(int decimes) {
  if (decimes < 600) return textDurada(decimes);
  final s = decimes % 600;
  final segons = '${s ~/ 10}'.padLeft(2, '0');
  return '${decimes ~/ 600}:$segons${s % 10 == 0 ? '' : ',${s % 10}'}';
}

/// Dècimes de segon: «6,5 s», «1 min 20 s».
String textDurada(num decimes) {
  final d = decimes.round();
  final s = d % 600;
  final segons = s % 10 == 0 ? '${s ~/ 10} s' : '${s ~/ 10},${s % 10} s';
  if (d < 600) return segons;
  return s == 0 ? '${d ~/ 600} min' : '${d ~/ 600} min $segons';
}
