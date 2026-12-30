import 'dart:io';
import 'dart:math';

import 'package:ardmx/features/v3/dades/corbes.dart';
import 'package:ardmx/features/v3/dades/model.dart';
import 'package:ardmx/features/v3/escenes/llum.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la transició es calcula com al firmware', () {
    final linies = File('test/v3/firmware/corbes.txt').readAsLinesSync();
    expect(linies, hasLength(20000));
    for (final linia in linies) {
      final [v0, v1, p, corba, inici, fi, r] = linia
          .split(' ')
          .map(int.parse)
          .toList();
      final tr = Transicio(
        Corba.values.firstWhere((c) => c.codi == corba),
        inici,
        fi,
      );
      expect(interpola(v0, v1, p, tr), r, reason: linia);
    }
  });

  test('un tant per cent torna igual', () {
    for (var p = 0; p <= 100; p++) {
      expect(percent(dePercent(p)), p);
    }
    expect((dePercent(0), dePercent(100)), (0, 255));
  });

  test('la roda tria colors amb el canal més alt a 255, i hi torna', () {
    for (var to = 0; to < 360; to += 7) {
      for (final s in [0.2, .5, 1.0]) {
        final [r, g, b] = canalsDe((to: to.toDouble(), saturacio: s));
        expect(max(r, max(g, b)), 255);
        final c = toDe(r, g, b)!;
        final dif = (c.to - to).abs();
        expect(min(dif, 360 - dif), lessThan(2));
        expect(c.saturacio, closeTo(s, .01));
      }
    }
    expect(canalsDe((to: 0, saturacio: 1)), [255, 0, 0]);
    expect(canalsDe((to: 120, saturacio: 1)), [0, 255, 0]);
    expect(canalsDe((to: 240, saturacio: 1)), [0, 0, 255]);
    // Un color fosc és el mateix color.
    expect(toDe(100, 50, 0)!.to, closeTo(toDe(255, 128, 0)!.to, 1));
    expect(toDe(0, 0, 0), isNull);
  });

  test('el cercle ensenya el color per la intensitat', () {
    ElementEvo e(String tipus) => ElementEvo(
      id: (dispositiu: 1, element: 1),
      nom: '',
      atributs: [
        for (final (i, t) in tipus.split('').indexed) Atribut(t, i + 1),
      ],
    );
    expect(colorQueSurt(e('RGB'), [128, 64, 0]), const Color(0xFF804000));
    expect(colorQueSurt(e('BGR'), [128, 64, 0]), const Color(0xFF004080));
    expect(colorQueSurt(e('IRGB'), [0, 255, 0, 0]), const Color(0xFF000000));
    expect(colorQueSurt(e('I'), [255]), const Color(0xFFFFCE82));
    expect(colorQueSurt(e('RGBW'), [0, 0, 0, 255]), const Color(0xFF999999));
  });

  test('les durades es llegeixen bé', () {
    expect(textDurada(300), '30 s');
    expect(textDurada(65), '6,5 s');
    expect(textDurada(1), '0,1 s');
    expect(textDurada(800), '1 min 20 s');
    expect(textDurada(1200), '2 min');
  });
}
