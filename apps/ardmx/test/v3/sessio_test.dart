import 'package:ardmx/core/bluetooth/bluetooth_connection_service.dart';
import 'package:ardmx/features/v3/comunicacio/connexio_rapida.dart';
import 'package:ardmx/features/v3/comunicacio/cua_missatges.dart';
import 'package:ardmx/features/v3/comunicacio/errors.dart';
import 'package:ardmx/features/v3/dades/model.dart';
import 'package:ardmx/features/v3/dades/sessio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'evo_simulat.dart';

void main() {
  late EvoSimulat evo;
  late BluetoothSimulat bluetooth;
  late ProviderContainer c;
  late List<SessioEvo> estats;

  const tira = (element: (dispositiu: 1, element: 1), escena: 1);

  ControlSessio control() => c.read(sessioEvoProvider.notifier);
  SessioEvo sessio() => c.read(sessioEvoProvider);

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
    await control().llegeixTot();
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
    await control().llegeixTot();
    expect(sessio().fase, FaseSessio.aPunt);
    expect(sessio().estat.dispositius, isEmpty);
  });

  test('en arrossegar, es veu de seguida i l’EVO acaba amb l’últim', () async {
    await control().llegeixTot();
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
    await control().llegeixTot();
    evo.respon('V81=1|1|');
    final fet = control().posaValors(tira, {0: 9});
    expect(sessio().valors(tira)!.valors.first, 9);
    await expectLater(fet, throwsA(isA<ErrorEvo>()));
    expect(sessio().valors(tira)!.valors.first, 255);
  });

  test(
    'en tallar-se no es pot canviar res, i cap valor vell surt després',
    () async {
      await control().llegeixTot();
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
      await control().llegeixTot();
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
    await control().llegeixTot();
    expect(sessio().fase, FaseSessio.error);
    expect(sessio().error, isA<SenseResposta>());
  });

  group('connexió ràpida', () {
    test('només mentre es llegeix, també si la lectura falla', () async {
      await control().llegeixTot();
      expect(evo.rapida, [true, false]);
      evo.perd = 1000;
      await control().llegeixTot();
      expect(sessio().fase, FaseSessio.error);
      expect(evo.rapida, [true, false, true, false]);
    });

    test('si no es concedeix, tot va igual', () async {
      evo.negaRapida = true;
      await control().llegeixTot();
      expect(sessio().fase, FaseSessio.aPunt);
      await control().posaValors(tira, {0: 9});
      expect(sessio().valors(tira)!.valors.first, 9);
    });

    test('una pantalla la manté, i la recupera després d’un tall', () async {
      await control().llegeixTot();
      evo.rapida.clear();
      final deixa = c.read(connexioRapidaProvider).demana();
      await control().llegeixTot();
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
