import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'evo_simulat.dart';

/// L'EVO simulat de les proves ha de contestar com el firmware de debò. Les
/// converses les genera firmware/genera.py.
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
}
