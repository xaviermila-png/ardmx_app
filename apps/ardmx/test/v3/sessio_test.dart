import 'package:ardmx/core/bluetooth/bluetooth_connection_service.dart';
import 'package:ardmx/features/v3/comunicacio/connexio_rapida.dart';
import 'package:ardmx/features/v3/comunicacio/cua_missatges.dart';
import 'package:ardmx/features/v3/comunicacio/errors.dart';
import 'package:ardmx/features/v3/dades/feines_escenes.dart';
import 'package:ardmx/features/v3/dades/model.dart';
import 'package:ardmx/features/v3/dades/sessio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';

void main() {
  late EvoSimulat evo;
  late BluetoothSimulat bluetooth;
  late ProviderContainer c;
  late List<SessioEvo> estats;

  const tira = (element: (dispositiu: 1, element: 1), escena: 1);

  ControlSessio control() => c.read(sessioEvoProvider.notifier);
  SessioEvo sessio() => c.read(sessioEvoProvider);

  /// Espera també la lectura per darrere.
  Future<void> llegeixTotes() async {
    await control().llegeixTot();
    while (sessio().fase == FaseSessio.aPunt &&
        !Iterable.generate(
          sessio().estat.nombreEscenes,
        ).every((i) => sessio().estat.escenaLlegida(i + 1))) {
      await Future<void>.delayed(Duration.zero);
    }
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() async {
    evo = EvoSimulat();
    for (final m in [
      'V68=Cova dels pastors',
      'V84=0|3',
      'V84=1|Dia|100|200',
      'V80=2|1|4|focus|Focus',
      'V80=1|13|12|deco|Fons del cel',
      'V81=2|1|Focus|R:1|G:2|B:3|W:4',
      'V81=1|2|Lluna|I:4',
      'V81=1|1|Horitzó|R:1|G:2|B:3',
      'V82=1|1|1|R:255|G:100|B:0|I:128',
      'V83=1|1|1|3|20|80',
    ]) {
      expect(evo.respon(m), isNot(contains('ERROR')), reason: m);
    }
    bluetooth = BluetoothSimulat(evo);
    c = ProviderContainer(
      overrides: [
        bluetoothConnectionServiceProvider.overrideWith(() => bluetooth),
        cuaEvoProvider.overrideWith((ref) {
          final cua = CuaMissatges(
            evo,
            limit: const Duration(milliseconds: 60),
          );
          ref.onDispose(cua.tanca);
          return cua;
        }),
      ],
    );
    addTearDown(c.dispose);
    c.read(bluetoothConnectionServiceProvider);
    await bluetooth.connect(BluetoothSimulat.aparell);
    estats = [];
    c.listen(sessioEvoProvider, (_, ara) => estats.add(ara));
  });

  test('llegeix tot el que té l’EVO, i només les escenes actives', () async {
    await llegeixTotes();
    final e = sessio().estat;
    expect(sessio().fase, FaseSessio.aPunt);
    expect(e.pessebre, 'Cova dels pastors');
    expect(e.dispositius.map((d) => d.nom), ['Focus', 'Fons del cel']);
    expect(e.dispositius.last.elements.map((x) => x.nom), ['Horitzó', 'Lluna']);
    expect(e.canalsOcupats, 16);
    expect((e.nombreEscenes, e.maxEscenes), (3, 8));
    expect(e.escenes.keys, [1, 2, 3]);
    expect(e.escenes[1]!.transicio, 200);
    expect(e.valors, hasLength(9));
    expect(e.valors[tira], const ValorsElement([255, 100, 0], 128));
    expect(e.transicions[tira], const Transicio(Corba.outSuau, 20, 80));
    final progres = estats.map((s) => s.progres).nonNulls.toList();
    expect(progres.last, 1);
    expect(progres, orderedEquals([...progres]..sort()));
    expect(evo.maximEnCurs, 1);
  });

  test('un EVO buit també es pot llegir', () async {
    evo
      ..respon('V80=1|0')
      ..respon('V80=2|0')
      ..respon('V68=');
    await llegeixTotes();
    expect(sessio().fase, FaseSessio.aPunt);
    expect(sessio().estat.dispositius, isEmpty);
  });

  test('en arrossegar, es veu de seguida i l’EVO acaba amb l’últim', () async {
    await llegeixTotes();
    evo.rebudes.clear();
    evo.retard = const Duration(milliseconds: 3);
    late Future<void> ultim;
    for (var i = 0; i <= 200; i++) {
      ultim = control().posaValors(tira, {clauIntensitatVirtual: i});
    }
    expect(sessio().valors(tira)!.intensitat, 200);
    expect(sessio().estat.valors[tira]!.intensitat, 128);
    await ultim;
    expect(evo.rebudes, ['V82=1|1|1|I:0', 'V82=1|1|1|I:200']);
    expect(sessio().estat.valors[tira]!.intensitat, 200);
    expect(sessio().pendents, isEmpty);
  });

  test('si l’EVO no l’accepta, torna el valor que té l’EVO', () async {
    await llegeixTotes();
    evo.respon('V81=1|1|');
    final fet = control().posaValors(tira, {0: 9});
    expect(sessio().valors(tira)!.valors.first, 9);
    await expectLater(fet, throwsA(isA<ErrorEvo>()));
    expect(sessio().valors(tira)!.valors.first, 255);
  });

  test(
    'en tallar-se no es pot canviar res, i cap valor vell surt després',
    () async {
      await llegeixTotes();
      evo.perd = 1000;
      final fets = [
        for (final i in [1, 2])
          control()
              .posaValors(tira, {0: i})
              .then<Object?>((_) => null, onError: (e) => e),
      ];
      await Future<void>.delayed(Duration.zero);
      bluetooth.cau();
      expect(await Future.wait(fets), everyElement(isA<ConnexioTallada>()));
      expect(sessio().fase, FaseSessio.tallada);
      expect(sessio().pendents, isEmpty);
      await expectLater(
        control().posaValors(tira, {0: 3}),
        throwsA(isA<ConnexioTallada>()),
      );

      evo
        ..perd = 0
        ..respon('V82=1|1|1|R:77');
      evo.rebudes.clear();
      await bluetooth.connect(BluetoothSimulat.aparell);
      await llegeixTotes();
      // Mana el que té l'EVO.
      expect(sessio().valors(tira)!.valors.first, 77);
      expect(evo.rebudes.where((m) => m.contains('R:')), isEmpty);
    },
  );

  test('un tall a mitja lectura no deixa la pantalla llegint', () async {
    evo.retard = const Duration(milliseconds: 2);
    final lectura = control().llegeixTot();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    bluetooth.cau();
    await lectura;
    expect(sessio().fase, FaseSessio.tallada);
  });

  test('si l’EVO no respon, ho diu', () async {
    evo.perd = 1000;
    await llegeixTotes();
    expect(sessio().fase, FaseSessio.error);
    expect(sessio().error, isA<SenseResposta>());
  });

  test('s’obre amb la primera escena i llegeix la resta per darrere', () async {
    evo.retard = const Duration(milliseconds: 2);
    await control().llegeixTot();
    expect(sessio().potCanviar, isTrue);
    expect(sessio().estat.escenaLlegida(1), isTrue);
    expect(sessio().estat.escenaLlegida(2), isFalse);
    // Si s'obre la 3, passa davant de la 2.
    control().llegeixPrimer(3);
    evo.rebudes.clear();
    while (!sessio().estat.escenaLlegida(2)) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    final ordre = evo.rebudes.map((m) => m.split('|').first).toList();
    expect(ordre.indexOf('V89=3'), greaterThanOrEqualTo(0));
    expect(ordre.lastIndexOf('V89=3'), lessThan(ordre.indexOf('V89=2')));
  });

  test('un canvi mentre es llegeix per darrere no es perd', () async {
    evo.retard = const Duration(milliseconds: 1);
    await control().llegeixTot();
    await control().posaValors(tira, {0: 9});
    while (!sessio().estat.escenaLlegida(3)) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(sessio().valors(tira)!.valors.first, 9);
  });

  test('una escena que no cap en un tros es llegeix sencera', () async {
    evo.respon('V80=3|101|60|x|Gran');
    for (var e = 1; e <= 60; e++) {
      evo
        ..respon('V81=3|$e|Llum $e|I:$e')
        ..respon('V82=3|$e|2|I:${e * 4}');
    }
    await llegeixTotes();
    for (var e = 1; e <= 60; e++) {
      const s = 2;
      final id = (element: (dispositiu: 3, element: e), escena: s);
      expect(sessio().estat.valors[id], ValorsElement([e * 4]));
    }
    expect(evo.rebudes.where((m) => m.startsWith('V89=2|3|')).length, 5);
  });

  test('si es perd un paquet d’un tros, el torna a demanar', () async {
    evo.perdPaquet = 'V89=1|1|0';
    await llegeixTotes();
    expect(
      sessio().estat.valors[tira],
      const ValorsElement([255, 100, 0], 128),
    );
    expect(evo.rebudes.where((m) => m == 'V89=1|1|0'), hasLength(2));
  });

  test('la prova no es reintenta sola', () async {
    await llegeixTotes();
    evo.rebudes.clear();
    evo.perd = 1;
    await expectLater(
      control().prova(tira.element),
      throwsA(isA<SenseResposta>()),
    );
    expect(evo.rebudes, ['V87=1|1']);
    expect(await control().prova(tira.element), const Duration(seconds: 3));
  });

  group('eines', () {
    test('copiar posa colors i intensitats, i res més', () async {
      evo
        ..respon('V84=2|Nit|70|80')
        ..respon('V82=1|1|2|R:1|G:2|B:3|I:0')
        ..respon('V83=1|1|2|1|50|50');
      await llegeixTotes();
      await c.read(feinesEscenesProvider).copia(1, 2);
      while (!sessio().estat.escenaLlegida(2)) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(evo.respon('V82=1|1|2'), r'!V82=1|1|2|R:255|G:100|B:0|I:128$');
      expect(evo.respon('V83=1|1|2'), r'!V83=1|1|2|1|50|50$');
      expect(evo.respon('V84=2'), r'!V84=2|Nit|70|80$');
      expect(evo.respon('V82=1|1|1'), r'!V82=1|1|1|R:255|G:100|B:0|I:128$');
      expect(
        sessio().estat.valors[(element: tira.element, escena: 2)],
        const ValorsElement([255, 100, 0], 128),
      );
    });

    test(
      'bescanviar canvia llums i noms, i dues vegades ho deixa igual',
      () async {
        evo
          ..respon('V84=3|Nit|70|80')
          ..respon('V82=1|1|3|R:1|G:2|B:3|I:0');
        await llegeixTotes();
        String tot() => [
          for (var s = 1; s <= 3; s++) ...[
            evo.respon('V84=$s'),
            for (final e in ['1|1', '1|2', '2|1']) ...[
              evo.respon('V82=$e|$s'),
              evo.respon('V83=$e|$s'),
            ],
          ],
        ].join();
        final abans = tot();
        final feines = c.read(feinesEscenesProvider);
        await feines.bescanvia(1, 3);
        while (!sessio().estat.escenaLlegida(1)) {
          await Future<void>.delayed(Duration.zero);
        }
        expect(evo.respon('V82=1|1|1'), r'!V82=1|1|1|R:1|G:2|B:3|I:0$');
        expect(evo.respon('V82=1|1|3'), r'!V82=1|1|3|R:255|G:100|B:0|I:128$');
        expect(evo.respon('V84=1'), r'!V84=1|Nit|100|200$');
        expect(evo.respon('V84=3'), r'!V84=3|Dia|70|80$');
        expect(evo.respon('V83=1|1|1'), r'!V83=1|1|1|3|20|80$');
        expect(sessio().estat.escenes[1]!.nom, 'Nit');
        await feines.bescanvia(1, 3);
        expect(tot(), abans);
      },
    );
  });

  group('paràmetres', () {
    setUp(() async {
      evo.respon('V88=final|3|2');
      await llegeixTotes();
      await control().comencaAConfigurar();
    });

    test('noms, cançó i volum', () async {
      await control().posaPessebre('Betlem');
      await control().posaDescripcio('A l’església');
      await control().posaCanco(3);
      await control().posaVolum(7);
      expect((evo.pessebre, evo.canco), ('Betlem', 3));
      expect(sessio().estat.pessebre, 'Betlem');
      expect((sessio().canco, sessio().volum), (3, 7));
      expect((await control().parametres()).descripcio, 'A l’església');
      expect(evo.respon('V16=?'), r'!V16=7.00$');
      expect(evo.respon('V50=?'), r'!V50=0.00$');
      expect(evo.configurant, isTrue);
    });

    test('després de posar un PIN es pot continuar', () async {
      await control().posaPin('1234');
      expect((await control().parametres()).pin, '1234');
      await control().posaPin('4321');
      await control().posaValors(tira, {0: 9});
      await control().treuPin();
      expect(evo.pin, '');
    });

    test('el reset ho esborra un sol cop, i conserva què fa', () async {
      evo.perd = 1;
      await control().reset();
      expect(evo.resets, 1);
      expect(sessio().fase, FaseSessio.aPunt);
      expect(sessio().estat.dispositius, isEmpty);
      expect(sessio().estat.nombreEscenes, 4);
      expect(sessio().cicle.desat, QueHaDeFer.escenaFixa);
      expect(evo.respon('V41=?'), r'!V41=0.00$');
      expect(evo.respon('V42=?'), r'!V42=0.00$');
      expect(evo.respon('V50=?'), r'!V50=0.00$');
    });

    test('el nom Bluetooth reinicia l’EVO i desconnecta', () async {
      await control().posaNomBluetooth('COVA');
      expect((evo.nomBluetooth, evo.reinicis), ('COVA', 1));
      await Future<void>.delayed(Duration.zero);
      expect((sessio().fase, sessio().reiniciant), (FaseSessio.tallada, true));
      await bluetooth.connect(BluetoothSimulat.aparell);
      await llegeixTotes();
      expect((sessio().fase, sessio().reiniciant), (FaseSessio.aPunt, false));
    });
  });

  group('connexió ràpida', () {
    test('només mentre es llegeix, també si la lectura falla', () async {
      await llegeixTotes();
      expect(evo.rapida, [true, false]);
      evo.perd = 1000;
      await llegeixTotes();
      expect(sessio().fase, FaseSessio.error);
      expect(evo.rapida, [true, false, true, false]);
    });

    test('si no es concedeix, tot va igual', () async {
      evo.negaRapida = true;
      await llegeixTotes();
      expect(sessio().fase, FaseSessio.aPunt);
      await control().posaValors(tira, {0: 9});
      expect(sessio().valors(tira)!.valors.first, 9);
    });

    test('una pantalla la manté, i la recupera després d’un tall', () async {
      await llegeixTotes();
      evo.rapida.clear();
      final deixa = c.read(connexioRapidaProvider).demana();
      await llegeixTotes();
      expect(evo.rapida, [true], reason: 'llegir no l’ha de treure');
      bluetooth.cau();
      await Future<void>.delayed(Duration.zero);
      await bluetooth.connect(BluetoothSimulat.aparell);
      await Future<void>.delayed(Duration.zero);
      expect(evo.rapida, [true, true]);
      deixa();
      deixa();
      expect(evo.rapida, [true, true, false]);
    });
  });
}
