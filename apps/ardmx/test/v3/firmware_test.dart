import 'dart:io';

import 'package:ardmx/features/v3/simulador/evo_simulat.dart';
import 'package:flutter_test/flutter_test.dart';

/// L'EVO simulat ha de contestar i treure el mateix DMX que el firmware de debò.
/// Les mostres les generen firmware/genera.py i genera_temps.py.
void main() {
  test('l’EVO simulat contesta igual que el firmware', () {
    final evo = EvoSimulat();
    final linies = File('test/v3/firmware/converses.txt').readAsLinesSync();
    expect(linies.length, greaterThan(5000));
    for (final (i, linia) in linies.indexed) {
      final [pregunta, resposta] = linia.split('\t');
      expect(
        evo.respon('V$pregunta'),
        resposta,
        reason: 'línia ${i + 1}: $pregunta',
      );
    }
  });

  test('mentre passa el temps, treu el mateix DMX que el firmware', () {
    final linies = File('test/v3/firmware/temps.txt').readAsLinesSync();
    expect(linies.length, greaterThan(10000));
    var ara = 0;
    var evo = EvoSimulat();
    final diferencies = <String>[];
    for (final (i, linia) in linies.indexed) {
      final [t, que, dades, ...resta] = linia.split('\t');
      ara = int.parse(t);
      String? surt, esperat;
      switch (que) {
        case 'nou':
          evo = EvoSimulat(rellotge: () => ara)..reinicia();
        case 'm':
          surt = evo.respon('V$dades');
          esperat = resta.single;
        case 'v':
          evo.volta();
        case 'd':
          evo.volta();
          surt = evo.dmx(1, 48).join(',');
          esperat = dades;
        case 'p':
          evo.premPolsador();
        case 'b':
          evo.connectat = dades == '1';
        case 'r':
          evo.reinicia();
      }
      if (surt != esperat) {
        diferencies.add('línia ${i + 1} ($que $dades)\n  $surt\n  $esperat');
      }
    }
    expect(
      diferencies,
      isEmpty,
      reason: '${diferencies.length}: ${diferencies.take(3).join('\n')}',
    );
  });
}
