import 'dart:async';
import 'dart:convert';

import 'package:ardmx/features/v3/comunicacio/client_evo.dart';
import 'package:ardmx/features/v3/comunicacio/cua_missatges.dart';
import 'package:ardmx/features/v3/comunicacio/errors.dart';
import 'package:ardmx/features/v3/comunicacio/trames.dart';
import 'package:ardmx/features/v3/comunicacio/ultim_valor.dart';
import 'package:ardmx/features/v3/dades/model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ardmx/features/v3/simulador/evo_simulat.dart';

const limit = Duration(milliseconds: 60);

void main() {
  late EvoSimulat evo;
  late CuaMissatges cua;
  late ClientEvo client;

  setUp(() {
    evo = EvoSimulat();
    cua = CuaMissatges(evo, limit: limit);
    client = ClientEvo(cua);
    evo
      ..respon('V80=1|1|12|deco|Cova')
      ..respon('V81=1|1|Habitació|R:1|G:2|B:3')
      ..respon('V81=1|2|Foc|I:4');
    addTearDown(cua.tanca);
  });

  const tira = (dispositiu: 1, element: 1);

  group('trames', () {
    test('una lletra amb accent partida entre dos paquets', () {
      final lector = LectorTrames();
      final bytes = utf8.encode('!V81=1|1|Habitació|I:1\$');
      expect(
        [
          for (final b in bytes) ...lector.afegeix([b]),
        ],
        [(index: 81, text: '1|1|Habitació|I:1')],
      );
    });

    test('una trama tallada no espatlla la següent', () {
      final lector = LectorTrames();
      expect(lector.afegeix(utf8.encode('soroll!V82=1|1|1|R:2!V64=x\$')), [
        (index: 64, text: 'x'),
      ]);
    });
  });

  test('un missatge cada vegada, encara que se’n demanin molts', () async {
    evo.retard = const Duration(milliseconds: 1);
    await Future.wait([
      for (var s = 1; s <= 8; s++) client.transicio(tira, s),
      client.numerosDispositius(),
      client.pessebre(),
    ]);
    expect(evo.maximEnCurs, 1);
    expect(evo.rebudes, hasLength(10));
  });

  test('si es perd una resposta, es reintenta', () async {
    evo.perd = 1;
    expect(await client.numerosElements(1), [1, 2]);
    expect(evo.rebudes, ['V81=1', 'V64=?', 'V81=1']);
  });

  test('un ERROR tardà no es pren per la resposta del reintent', () async {
    // El primer intent dona un ERROR que arriba quan ja s'ha acabat el temps.
    // El segon ha d'anar bé, perquè mentrestant l'element ja existeix.
    evo
      ..tard = 1
      ..tardanca = limit * 1.5;
    final resposta = client.valors(
      const ElementEvo(
        id: (dispositiu: 1, element: 3),
        nom: 'Nou',
        atributs: [Atribut('I', 5)],
      ),
      1,
    );
    await Future<void>.delayed(limit ~/ 2);
    evo.respon('V81=1|3|Nou|I:5');
    expect((await resposta).valors, [0]);
  });

  test('una resposta tardana no la rep el missatge següent', () async {
    evo
      ..tard = 1
      ..tardanca = limit * 5;
    final errors = await Future.wait([
      client.posaNombreEscenes(9).then<Object?>((_) => null, onError: (e) => e),
      client.escena(2).then<Object?>((e) => e.numero, onError: (e) => e),
    ]);
    // El primer acaba amb el seu error o sense resposta, però el segon mai
    // no rep l'ERROR|nombre del primer.
    expect(errors.first, isA<ErrorComunicacio>());
    expect(errors.last, anyOf(2, isA<SenseResposta>()));
  });

  test('sense cap resposta, falla i la cua continua viva', () async {
    evo.perd = 1000;
    await expectLater(client.escena(1), throwsA(isA<SenseResposta>()));
    evo.perd = 0;
    expect((await client.escena(1)).durada, 50);
  });

  test('en tallar-se, tot el que esperava falla de seguida', () async {
    evo.perd = 1000;
    final errors = [
      for (var i = 0; i < 3; i++)
        client.escena(1).then<Object?>((_) => null, onError: (e) => e),
    ];
    await Future<void>.delayed(Duration.zero);
    final rellotge = Stopwatch()..start();
    cua.talla();
    expect(await Future.wait(errors), everyElement(isA<ConnexioTallada>()));
    expect(rellotge.elapsed, lessThan(limit));
    evo.perd = 0;
    expect((await client.escena(1)).numero, 1);
    expect(evo.rebudes, ['V84=1', 'V84=1']);
  });

  test('els errors de l’EVO surten amb paraules normals', () async {
    const cova = DispositiuEvo(
      numero: 1,
      adreca: 1,
      canals: 12,
      model: 'deco',
      nom: 'Cova',
    );
    const altre = DispositiuEvo(
      numero: 2,
      adreca: 5,
      canals: 12,
      model: 'deco',
      nom: 'Cel',
    );
    await expectLater(
      client.posaDispositiu(altre),
      throwsA(
        isA<ErrorEvo>().having(
          (e) => e.missatge(const EstatEvo(dispositius: [cova])),
          'missatge',
          'Trepitja «Cova», que ocupa els canals 1 a 12.',
        ),
      ),
    );
  });

  test('dues X al mateix element: cadascuna va al seu canal', () async {
    const focus = ElementEvo(
      id: (dispositiu: 2, element: 1),
      nom: 'Focus',
      atributs: [
        Atribut('I', 1),
        Atribut('R', 2),
        Atribut('G', 3),
        Atribut('B', 4),
        Atribut('W', 5),
        Atribut('E', 6),
        Atribut('X', 7),
        Atribut('X', 8),
      ],
    );
    evo.respon('V80=2|20|8|focus|Focus');
    await client.posaElement(focus);
    final v = await client.posaValors(focus, 2, 20, {0: 200, 6: 11, 7: 22});
    expect(v.valors, [200, 0, 0, 0, 0, 0, 11, 22]);
    expect(v.intensitat, isNull);
  });

  test('els valors finals són els del firmware', () async {
    final e = (await client.element(tira))!;
    final v = await client.posaValors(e, 1, 1, {
      0: 255,
      1: 121,
      2: 20,
      clauIntensitatVirtual: 166,
    });
    expect(v.intensitat, 166);
    // V79 torna els valors finals. Enviar-hi els mateixos no canvia res.
    expect(await client.posaFinals(1, 1, v.finals(e)), v.finals(e));
    expect(await client.valors(e, 1), v);
  });

  group('controls lliscants', () {
    test('un sol enviament en curs i sempre surt l’últim valor', () async {
      final enviats = <Map<int, int>>[];
      var alhora = 0, maxim = 0;
      final u = UltimValor<String, Map<int, int>>(
        envia: (_, v) async {
          if (++alhora > maxim) maxim = alhora;
          await Future<void>.delayed(const Duration(milliseconds: 2));
          enviats.add(v);
          alhora--;
        },
        ajunta: (a, b) => {...a, ...b},
      );
      late Future<void> ultim;
      for (var i = 0; i <= 100; i++) {
        ultim = u.posa('a', {0: i});
      }
      unawaited(u.posa('a', {1: 7}));
      await ultim;
      expect(maxim, 1);
      expect(enviats, [
        {0: 0},
        {0: 100, 1: 7},
      ]);
      expect(u.teRes, isFalse);
    });

    test('un error a mitges no atura l’últim valor', () async {
      final enviats = <int>[];
      final u = UltimValor<String, int>(
        envia: (_, v) async {
          enviats.add(v);
          if (v == 1) throw const SenseResposta();
        },
        ajunta: (_, b) => b,
      );
      unawaited(u.posa('a', 1));
      await u.posa('a', 2);
      expect(enviats, [1, 2]);
    });
  });
}
