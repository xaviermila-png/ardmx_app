import 'package:ardmx/core/bluetooth/bluetooth_connection_service.dart';
import 'package:ardmx/features/v3/comu/nom_bytes.dart';
import 'package:ardmx/features/v3/comunicacio/cua_missatges.dart';
import 'package:ardmx/features/v3/comunicacio/errors.dart';
import 'package:ardmx/features/v3/dades/cataleg.dart';
import 'package:ardmx/features/v3/dades/feines_xarxa.dart';
import 'package:ardmx/features/v3/dades/model.dart';
import 'package:ardmx/features/v3/dades/sessio.dart';
import 'package:ardmx/features/v3/dades/xarxa.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';

void main() {
  late EvoSimulat evo;
  late BluetoothSimulat bluetooth;
  late ProviderContainer c;

  ControlSessio control() => c.read(sessioEvoProvider.notifier);
  SessioEvo sessio() => c.read(sessioEvoProvider);
  FeinesXarxa feines() => c.read(feinesXarxaProvider);
  DispositiuEvo d(int n) => sessio().estat.dispositiu(n)!;
  List<String> elements(int n) => [for (final e in d(n).elements) '$e'];

  /// Els missatges que canvien alguna cosa.
  List<String> canvis() => [
    for (final m in evo.rebudes)
      if (RegExp(r'^V(79|80|81|82|83)=').hasMatch(m) &&
          '|'.allMatches(m).length >
              (m.startsWith('V82') || m.startsWith('V83')
                  ? 2
                  : m.startsWith('V81')
                  ? 1
                  : 0))
        m,
  ];

  setUp(() async {
    evo = EvoSimulat()..respon('V84=0|2');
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
    c
      ..read(bluetoothConnectionServiceProvider)
      ..listen(sessioEvoProvider, (_, _) {})
      ..listen(feinesXarxaProvider, (_, _) {});
    await bluetooth.connect(BluetoothSimulat.aparell);
    await control().llegeixTot();
    evo.rebudes.clear();
  });

  group('afegir', () {
    test('un descodificador, amb quatre tires', () async {
      expect(await feines().afegeix(descodificador12, 'Cova', 1), 1);
      expect(canvis(), [
        'V80=1|1|12|descodificador-generic-12|Cova',
        'V81=1|1|Tira 1|R:1|G:2|B:3',
        'V81=1|2|Tira 2|R:4|G:5|B:6',
        'V81=1|3|Tira 3|R:7|G:8|B:9',
        'V81=1|4|Tira 4|R:10|G:11|B:12',
      ]);
      expect(d(1).tipus, 'Descodificador de 12 canals');
      expect(d(1).elements, hasLength(4));
      expect(sessio().potCanviar, isTrue);
    });

    test('un focus de 8 canals té la intensitat a dalt a totes les escenes, '
        'també sobre canals amb valors vells', () async {
      evo.respon('V79=20|3|1|2|3|4|5|6|7|8');
      await feines().afegeix(focusRgbw8, 'Focus de la dreta', 20);
      // El nom del dispositiu fa 17 bytes: no hi cap.
      expect(elements(1), ['Focus I:1 R:2 G:3 B:4 W:5 E:6 X:7 X:8']);
      for (var s = 1; s <= 8; s++) {
        expect(
          evo.respon('V82=1|1|$s'),
          '!V82=1|1|$s|I:255|R:0|G:0|B:0|W:0|E:0|X:0|X:0\$',
        );
      }
    });

    test('focus de 4 i de 3 canals, amb el nom del dispositiu', () async {
      await feines().afegeix(focusRgbw4, 'Església', 1);
      await feines().afegeix(focusRgb3, 'Lluna', 5);
      expect(elements(1), ['Església R:1 G:2 B:3 W:4']);
      expect(elements(2), ['Lluna R:1 G:2 B:3']);
    });

    test('proposa el primer forat on hi cap', () async {
      EstatEvo e() => sessio().estat;
      expect(e().primeraAdreca(12), 1);
      await feines().afegeix(focusRgbw4, 'A', 5);
      expect((e().primeraAdreca(4), e().primeraAdreca(12)), (1, 9));
      await feines().afegeix(descodificador12, 'B', 499);
      expect(e().trepitjat(490, 9), isNull);
      expect(e().trepitjat(490, 10)!.nom, 'B');
      expect(e().trepitjat(495, 12, excepte: 2), isNull);
      expect((e().primerNumeroLliure, ultimaAdreca(12)), (3, 499));
    });

    test('si l’EVO diu que trepitja, no canvia res i diu quin', () async {
      await feines().afegeix(focusRgbw4, 'Focus', 5);
      final abans = sessio().estat;
      await expectLater(
        feines().afegeix(descodificador12, 'Cova', 1),
        throwsA(
          isA<ErrorEvo>().having(
            (e) => e.missatge(abans),
            'missatge',
            'Trepitja «Focus», que ocupa els canals 5 a 8.',
          ),
        ),
      );
      expect(sessio().estat.dispositius, hasLength(1));
      expect(sessio().potCanviar, isTrue);
    });
  });

  group('un descodificador', () {
    setUp(() async {
      await feines().afegeix(descodificador12, 'Cova', 13);
      evo
        ..respon('V82=1|1|1|R:200|G:100|B:0|I:255')
        ..respon('V83=1|2|1|3|20|80');
      evo.rebudes.clear();
    });

    test('separar: primer es redueix la tira i després els altres', () async {
      final s = Sortida(d(1), 1);
      expect(s.forma, FormaSortida.tira);
      expect(s.nomsSiSepara, ['Tira 1']);
      await feines().separa(d(1), s, {1: 'Foc', 2: 'Torxa', 3: 'Habitació'});
      expect(canvis(), [
        'V81=1|1|Foc|I:1',
        'V81=1|5|Torxa|I:2',
        'V81=1|6|Habitació|I:3',
      ]);
      expect(Sortida(d(1), 1).forma, FormaSortida.llums);
      expect(Sortida(d(1), 1).elements.map((e) => e.nom), [
        'Foc',
        'Torxa',
        'Habitació',
      ]);
      expect(evo.respon('V79=13|1|x'), contains('ERROR'));
      expect(evo.respon('V82=1|5|1'), r'!V82=1|5|1|I:100$');
    });

    test('ajuntar: primer es treuen els que sobren', () async {
      await feines().separa(d(1), Sortida(d(1), 1), {1: 'A', 2: 'B', 3: 'C'});
      evo.rebudes.clear();
      final s = Sortida(d(1), 1);
      expect(s.nomsSiAjunta, ['A', 'B', 'C']);
      await feines().ajunta(d(1), s, 'Entrada');
      expect(canvis(), ['V81=1|5|', 'V81=1|6|', 'V81=1|1|Entrada|R:1|G:2|B:3']);
      expect(Sortida(d(1), 1).forma, FormaSortida.tira);
      expect(evo.respon('V82=1|1|1'), r'!V82=1|1|1|R:255|G:128|B:0|I:200$');
    });

    test('un tall a mitges: en tornar es veu i es pot acabar', () async {
      evo.enRebre = (m) {
        if (m.startsWith('V81=1|6|Hab')) bluetooth.cau();
      };
      await expectLater(
        feines().separa(d(1), Sortida(d(1), 1), {
          1: 'Foc',
          2: 'Torxa',
          3: 'Hab',
        }),
        throwsA(isA<ConnexioTallada>()),
      );
      expect(sessio().fase, FaseSessio.tallada);
      evo
        ..enRebre = null
        ..respon('V81=1|6|');
      await bluetooth.connect(BluetoothSimulat.aparell);
      await control().llegeixTot();
      var s = Sortida(d(1), 1);
      expect(s.forma, FormaSortida.aMitges);
      expect(s.perSeparar, [3]);
      evo.rebudes.clear();
      await feines().separa(d(1), s, {3: 'Habitació'});
      expect(canvis(), ['V81=1|6|Habitació|I:3']);
      s = Sortida(d(1), 1);
      expect(s.elements.map((e) => e.nom), ['Foc', 'Torxa', 'Habitació']);

      // I des de mitges també es pot tornar enrere.
      evo.respon('V81=1|1|');
      await control().llegeixTot();
      await feines().ajunta(d(1), Sortida(d(1), 1), 'Tira 1');
      expect(Sortida(d(1), 1).forma, FormaSortida.tira);
    });

    test('si l’EVO deixa de respondre a mitges, no queda encallat', () async {
      evo.enRebre = (m) {
        if (m.startsWith('V81=1|5|')) evo.perd = 1000;
      };
      await expectLater(
        feines().separa(d(1), Sortida(d(1), 1), {1: 'A', 2: 'B', 3: 'C'}),
        throwsA(isA<SenseResposta>()),
      );
      expect((sessio().fase, sessio().feina), (FaseSessio.error, null));
      evo
        ..enRebre = null
        ..perd = 0;
      await control().llegeixTot();
      expect(sessio().potCanviar, isTrue);
      expect(Sortida(d(1), 1).perSeparar, [3]);
    });

    test('canviar l’adreça s’emporta colors i transicions', () async {
      await control().llegeixTot();
      const id = (element: (dispositiu: 1, element: 1), escena: 1);
      const t = (element: (dispositiu: 1, element: 2), escena: 1);
      final valors = sessio().estat.valors[id];
      await feines().canviaAdreca(d(1), 100);
      while (!sessio().estat.escenaLlegida(2)) {
        await Future<void>.delayed(Duration.zero);
      }
      expect((d(1).adreca, d(1).nom), (100, 'Cova'));
      expect(sessio().estat.valors[id], valors);
      expect(
        sessio().estat.transicions[t],
        const Transicio(Corba.outSuau, 20, 80),
      );
    });

    test(
      'canviar el nom conserva l’adreça, i treure’l només el treu a ell',
      () async {
        await feines().afegeix(focusRgb3, 'Lluna', 1);
        await feines().canviaNom(d(1), 'Fons del cel');
        expect((d(1).adreca, d(1).nom), (13, 'Fons del cel'));
        await feines().treu(d(1));
        expect(sessio().estat.dispositius.map((d) => d.nom), ['Lluna']);
        expect(
          sessio().estat.valors.keys.where((k) => k.element.dispositiu == 1),
          isEmpty,
        );
      },
    );

    test('canviar el nom d’un llum no toca res més', () async {
      await feines().canviaNomElement((dispositiu: 1, element: 2), 'Celler');
      expect(canvis(), ['V81=1|2|Celler|R:4|G:5|B:6']);
      expect(d(1).elements[1].nom, 'Celler');
      expect(evo.respon('V83=1|2|1'), r'!V83=1|2|1|3|20|80$');
      // Un llum que ja no hi és no s'ha de tornar a crear.
      evo.rebudes.clear();
      await feines().canviaNomElement((dispositiu: 1, element: 9), 'Fantasma');
      expect(evo.rebudes, isEmpty);
    });

    test('mentre es fa una feina no se’n pot començar cap altra', () async {
      final primera = feines().canviaNom(d(1), 'A');
      expect(sessio().potCanviar, isFalse);
      await expectLater(
        feines().canviaNom(d(1), 'B'),
        throwsA(isA<ErrorComunicacio>()),
      );
      await primera;
      expect(d(1).nom, 'A');
    });
  });

  test('una sortida amb un element que en surt no es toca', () async {
    evo
      ..respon('V80=1|1|12|descodificador-generic-12|Cova')
      ..respon('V81=1|1|Focus|R:1|G:2|B:3|W:4');
    await control().llegeixTot();
    expect(Sortida(d(1), 1).forma, FormaSortida.altra);
    expect(Sortida(d(1), 2).forma, FormaSortida.altra);
    expect(Sortida(d(1), 3).forma, FormaSortida.aMitges);
  });

  test('els noms es tallen per bytes, sense partir cap lletra', () {
    expect(tallaNom('Habitació gran', 15), 'Habitació gran');
    expect(tallaNom('Habitació grans', 15), 'Habitació gran');
    expect(tallaNom('àààààààà', 15), 'ààààààà');
    expect(tallaNom(r'a|b$c!d', 15), 'abcd');
    expect(tallaNom('😀😀😀😀', 15), '😀😀😀');
    const limit = LimitBytes(4);
    TextEditingValue v(String t) => TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
    expect(limit.formatEditUpdate(v('abc'), v('abcà')).text, 'abc');
    expect(limit.formatEditUpdate(v('abc'), v('abcd')).text, 'abcd');
  });
}
