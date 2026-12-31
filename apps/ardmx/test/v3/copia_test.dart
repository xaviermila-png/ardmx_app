import 'dart:convert';
import 'dart:io';

import 'package:ardmx/core/bluetooth/bluetooth_connection_service.dart';
import 'package:ardmx/features/v3/comunicacio/cua_missatges.dart';
import 'package:ardmx/features/v3/comunicacio/errors.dart';
import 'package:ardmx/features/v3/configuracio/fitxers.dart';
import 'package:ardmx/features/v3/comu/textos.dart';
import 'package:ardmx/features/v3/dades/copia.dart';
import 'package:ardmx/features/v3/dades/model.dart';
import 'package:ardmx/features/v3/dades/sessio.dart';
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';
import 'package:ardmx/features/v3/simulador/exemple.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';

/// Un pessebre amb tot el que es pot desar, també a les escenes 4 a 8.
EvoSimulat ple({String queFa = 'final|3|2'}) {
  final evo = EvoSimulat();
  posaExemple(evo);
  for (final m in [
    'V69=Fet amb molsa, escorça i paciència',
    'V84=7|Recuperable|1|41999',
    // El firmware conserva el color encara que no faci llum.
    'V82=1|5|2|R:9|G:200|B:31|I:0',
    'V82=1|6|8|R:1|G:2|B:3|I:77',
    'V82=2|1|6|R:5|G:6|B:7|W:8|I:9',
    'V83=1|1|8|1|33|33',
    'V83=3|2|5|2|10|10',
    // Un element de tota mena: amb I de veritat, estrobo i dues X.
    'V80=9|300|9|focus-rar|Focus estrany',
    'V81=9|7||I:1|R:2|G:3|B:4|E:5|X:6|X:7',
    'V79=300|3|10|20|30|40|50|60|70',
    // RGB sense I, amb una X.
    'V80=4|400|5|focus-x|',
    'V81=4|3|Amb X|R:1|G:2|B:3|X:5',
    'V79=400|1|100|50|25|0|222',
    'V77=0|5|10|2|0|0',
    'V77=9|70|3|0|450|128',
    'V88=$queFa',
    'V85=1',
    'V50=4',
    'V00=3',
    'V40=460',
    'V50=0',
    'V16=11',
    'V88=desat',
  ]) {
    final r = evo.respon(m);
    expect(r ?? '', isNot(contains('ERROR')), reason: m);
  }
  return evo;
}

class FitxersSimulats extends Fitxers {
  String? nom, text;
  @override
  Future<bool> desa(String nom, String text) async {
    this.nom = nom;
    this.text = text;
    return true;
  }

  @override
  Future<String?> tria() async => text;
}

void main() {
  late EvoSimulat evo;
  late BluetoothSimulat bluetooth;
  late ProviderContainer c;

  ControlSessio control() => c.read(sessioEvoProvider.notifier);
  SessioEvo sessio() => c.read(sessioEvoProvider);
  String desat(EvoSimulat e) => jsonEncode(e.desa());

  Future<void> connecta(EvoSimulat nou) async {
    evo = nou;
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
    c.listen(sessioEvoProvider, (_, _) {});
    await control().llegeixTot();
    // Com a l'app: a Configuració, el pessebre s'atura.
    await control().comencaAConfigurar();
  }

  for (final queFa in ['final|1', 'final|2', 'final|3|2']) {
    test('exporta i importa a un altre EVO, i queda igual: $queFa', () async {
      final origen = ple(queFa: queFa);
      await connecta(origen);
      final abans = desat(origen);
      final copia = await control().exporta();
      expect(desat(origen), abans, reason: 'exportar no canvia res');
      final llegida = CopiaEvo.llegeix(copia.text);
      expect(llegida.text, copia.text);

      // Un altre EVO, amb un altre pessebre, un altre nom i un PIN.
      final desti = EvoSimulat(pin: '')..nomBluetooth = 'ALTRE';
      for (final m in [
        'V84=0|8',
        'V84=1|Vella|20000|10000',
        'V80=5|2|12|x|Vell',
        'V81=5|1|Vell|I:1',
        'V82=5|1|4|I:255',
        'V77=4|1|1|1|0|0',
        'V69=Vella',
      ]) {
        desti.respon(m);
      }
      await connecta(desti);
      await control().importa(llegida);
      expect(desti.configurant, isTrue);
      final esperat = jsonDecode(abans) as Map<String, dynamic>
        ..['nomBluetooth'] = 'ALTRE';
      expect(jsonDecode(desat(desti)), esperat);
      expect(sessio().fase, FaseSessio.aPunt);
      expect(sessio().feina, isNull);
      expect(sessio().estat.pessebre, 'Cova dels pastors');
      expect(sessio().estat.dispositius, hasLength(5));

      // Els missatges de debò, per comparar-los amb el firmware.
      if (const String.fromEnvironment('MISSATGES') case final f
          when f.isNotEmpty) {
        File(
          '$f-${queFa.replaceAll('|', '')}.txt',
        ).writeAsStringSync(desti.rebudes.join('\n'));
        // I les consultes, amb el que ha de contestar en acabar.
        final consultes = desti.rebudes
            .where(
              (m) => RegExp(
                r'^V(\d\d=\?|(77|80|84)=\d+|81=\d+(\|\d+)?|89=.*)$',
              ).hasMatch(m),
            )
            .toSet()
            .toList();
        File('$f-${queFa.replaceAll('|', '')}-fi.txt').writeAsStringSync(
          [for (final m in consultes) '$m\t${desti.respon(m)}'].join('\n'),
        );
      }
    });
  }

  test('un EVO buit, i un amb una sola escena en automàtic', () async {
    for (final nombre in [4, 1]) {
      final origen = EvoSimulat();
      if (nombre == 1) {
        origen
          ..respon('V88=final|1')
          ..respon('V84=0|1')
          ..respon('V84=1|Única|41000|1000');
      }
      await connecta(origen);
      final abans = desat(origen);
      final copia = CopiaEvo.llegeix((await control().exporta()).text);
      await connecta(ple());
      await control().importa(copia);
      final ara = jsonDecode(desat(evo)) as Map<String, dynamic>;
      final esperat = jsonDecode(abans) as Map<String, dynamic>;
      if (nombre == 4) {
        // No es pot tornar a «no triat»: es queda el que hi havia.
        expect(ara.remove('desat'), isNot(esperat.remove('desat')));
      }
      expect(ara, esperat);
    }
  });

  test('si l’EVO no desa el mateix, ho diu', () async {
    await connecta(ple());
    final copia = await control().exporta();
    evo.enRebre = (t) {
      if (t.startsWith('V88=final|3')) evo.respon('V82=1|1|1|I:3');
    };
    await expectLater(
      control().importa(copia),
      throwsA(isA<ImportacioDiferent>()),
    );
    expect(sessio().fase, FaseSessio.aPunt);
  });

  test('si es talla a mitges, repetir-la ho deixa tot bé', () async {
    await connecta(ple());
    final copia = await control().exporta();
    final abans = desat(evo);
    evo.enRebre = (t) {
      if (t.startsWith('V81=3|1|')) bluetooth.cau();
    };
    await expectLater(
      control().importa(copia),
      throwsA(isA<ConnexioTallada>()),
    );
    expect(sessio().fase, FaseSessio.tallada);
    expect(sessio().feina, isNull);
    evo.enRebre = null;
    await bluetooth.connect(BluetoothSimulat.aparell);
    await control().llegeixTot();
    await control().comencaAConfigurar();
    await control().importa(copia);
    expect(desat(evo), abans);
  });

  test('els fitxers dolents es rebutgen sencers', () async {
    await connecta(ple());
    final bo = (await control().exporta()).text;
    void dolent(String text, FitxerDolent per) => expect(
      () => CopiaEvo.llegeix(text),
      throwsA(same(per)),
      reason: text.substring(0, text.length.clamp(0, 80)),
    );
    dolent('', FitxerDolent.noEsDeLaV3);
    dolent('hola', FitxerDolent.noEsDeLaV3);
    dolent('[1]', FitxerDolent.noEsDeLaV3);
    dolent('{"a":1}', FitxerDolent.noEsDeLaV3);
    dolent(bo.substring(0, bo.length ~/ 2), FitxerDolent.noEsDeLaV3);
    dolent(
      '{"origen":"ARDMX_EVO","versio_esquema":1,"canals":[]}',
      FitxerDolent.deLaV2,
    );
    void canvia(void Function(Map<String, dynamic>) f, [FitxerDolent? per]) {
      final d = jsonDecode(bo) as Map<String, dynamic>;
      f(d);
      dolent(jsonEncode(d), per ?? FitxerDolent.malmes);
    }

    canvia((d) => d['versio'] = 2, FitxerDolent.massaNou);
    for (final clau in (jsonDecode(bo) as Map).keys) {
      if (const {'format', 'versio', 'feta'}.contains(clau)) continue;
      canvia((d) => d.remove(clau));
    }
    canvia((d) => d['volum'] = 31);
    canvia((d) => d['pessebre'] = r'a$b');
    canvia((d) => d['queFa']['escena'] = 4);
    canvia((d) => d['escenes'].removeLast());
    canvia((d) => d['aparells'][1]['adreca'] = 5);
    canvia((d) => d['aparells'][1]['numero'] = 1);
    canvia((d) => d['aparells'][0]['nom'] = 'n' * 25);
    canvia((d) => d['aparells'][0]['llums'][0]['atributs'] = ['I:13']);
    canvia((d) => d['aparells'][0]['llums'][0]['atributs'] = ['I:2']);
    canvia((d) => d['aparells'][0]['llums'][0]['escenes'][7]['fi'] = 34);
    canvia(
      (d) => d['aparells'][0]['llums'][3]['escenes'][0]['intensitat'] = null,
    );
    canvia(
      (d) => d['aparells'][0]['llums'][3]['escenes'][0]['valors'][0] = 256,
    );
    canvia((d) => d['sonsProgramats'][0]['canal'] = 511);
    canvia((d) => d['canals'] = 300);
    final llarg = jsonDecode(bo) as Map<String, dynamic>;
    llarg['escenes'][0]['durada'] = 41900;
    expect(
      () => CopiaEvo.llegeix(jsonEncode(llarg)),
      throwsA(
        isA<FitxerDolent>().having(
          (e) => e.missatge,
          '',
          contains('70 minuts'),
        ),
      ),
    );
  });

  test('el nom del fitxer', () {
    CopiaEvo copia(String nom) => CopiaEvo(
      estat: EstatEvo(pessebre: nom),
      descripcio: '',
      canco: 0,
      volum: 0,
      canals: 1,
      queFa: QueHaDeFer.noTriat,
      escenaFixa: 0,
      sons: const [],
      feta: DateTime(2026, 12, 31),
    );
    expect(
      copia('Nadal: la  cova/1').nomFitxer,
      'ardmx_v3_Nadal_la_cova1_2026-12-31.json',
    );
    expect(copia('').nomFitxer, 'ardmx_v3_2026-12-31.json');
  });

  group('la pantalla', () {
    Future<void> toca(WidgetTester tester, Finder f) async {
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      for (var i = 0; i < 6; i++) {
        await espera(tester);
      }
    }

    /// L'avís de baix tapa el botó uns segons.
    Future<void> esperaAvis(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 7));
      await espera(tester);
    }

    Future<FitxersSimulats> obre(WidgetTester tester, EvoSimulat evo) async {
      tester.view
        ..physicalSize = const Size(411, 869)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final f = FitxersSimulats();
      bluetooth = await obreApp(tester, evo, seccio: 'Eines', fitxers: f);
      return f;
    }

    testWidgets('exporta, es canvia tot, i en importar torna', (tester) async {
      evo = ple();
      final abans = desat(evo);
      final f = await obre(tester, evo);
      await toca(tester, find.text(TextosV3.exporta));
      expect(find.text(TextosV3.exportat), findsOneWidget);
      expect(f.nom, startsWith('ardmx_v3_Cova_dels_pastors_20'));
      await esperaAvis(tester);
      evo
        ..respon('V80=1|0')
        ..respon('V84=0|2');
      await toca(tester, find.text(TextosV3.importa));
      expect(
        find.textContaining(
          '3 escenes, 5 aparells, 13 llums, 2 sons o canals programats',
        ),
        findsOneWidget,
      );
      await toca(tester, find.text('Cancel·la'));
      expect(evo.respon('V80=1'), r'!V80=1|0$');
      await toca(tester, find.text(TextosV3.importa));
      await toca(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(TextosV3.importa),
        ),
      );
      expect(find.text(TextosV3.importat), findsOneWidget);
      expect(desat(evo), abans);
    });

    testWidgets('un fitxer de la Store no toca res', (tester) async {
      evo = ple();
      final f = await obre(tester, evo);
      final abans = desat(evo);
      f.text = '{"origen":"ARDMX_EVO","versio_esquema":1}';
      await toca(tester, find.text(TextosV3.importa));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('app ARDMX anterior'), findsOneWidget);
      expect(desat(evo), abans);
    });

    testWidgets('un tall a mitges avisa que cal repetir-la', (tester) async {
      evo = ple();
      final f = await obre(tester, evo);
      await toca(tester, find.text(TextosV3.exporta));
      expect(f.text, isNotNull);
      await esperaAvis(tester);
      evo.enRebre = (t) {
        if (t.startsWith('V81=3|1|')) bluetooth.cau();
      };
      await toca(tester, find.text(TextosV3.importa));
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(TextosV3.importa),
        ),
      );
      await espera(tester);
      await espera(tester);
      expect(find.textContaining(TextosV3.importaMitges), findsOneWidget);
    });
  });
}
