import 'dart:math';

import 'package:ardmx/features/v3/cicle/forma_llum.dart';
import 'package:ardmx/features/v3/cicle/grafic_cicle.dart';
import 'package:ardmx/features/v3/comu/tema.dart';
import 'package:ardmx/features/v3/dades/sessio.dart';
import 'package:ardmx/features/v3/escenes/llum.dart';
import 'package:ardmx/features/v3/pagina_v3.dart';
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';
import 'package:ardmx/features/v3/simulador/exemple.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'escenes_test.dart' show exemple;

void main() {
  const mobil = Size(411, 869), girat = Size(869, 411);

  void finestra(WidgetTester tester, Size mida, {double lletra = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = mida;
    tester.platformDispatcher.textScaleFactorTestValue = lletra;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  SessioEvo sessio(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(PaginaV3)),
  ).read(sessioEvoProvider);

  group('el que pinta és el que treu l’EVO', () {
    for (final llavor in [1, 2, 3, 4]) {
      testWidgets('pessebre $llavor', (tester) async {
        finestra(tester, mobil);
        var ara = 0;
        final evo = EvoSimulat(rellotge: () => ara);
        final atzar = Random(llavor);
        void ordre(String m) =>
            expect(evo.respon(m), isNot(contains('ERROR')), reason: m);
        posaExemple(evo);
        final escenes = [3, 8, 2, 5][llavor - 1];
        ordre('V84=0|$escenes');
        ordre('V80=4|40|8|focus-generic-rgbw-8|Focus gran');
        ordre('V81=4|1|Focus|I:1|R:2|G:3|B:4|W:5|E:6|X:7|X:8');
        ordre('V88=final|1');
        final corbes = <int>{};
        for (var s = 1; s <= escenes; s++) {
          int v() => atzar.nextInt(4) == 0 ? 0 : atzar.nextInt(256);
          ordre('V84=$s|E$s|${1 + atzar.nextInt(60)}|${1 + atzar.nextInt(90)}');
          ordre('V79=40|$s|${[for (var i = 0; i < 8; i++) v()].join('|')}');
          for (final d in evo.aparells) {
            for (final e in d.elements) {
              final id = '${e.id.dispositiu}|${e.id.element}|$s';
              if (llavor > 1) {
                ordre(
                  'V82=$id|${[for (final a in e.atributs) '${a.tipus}:${v()}', if (e.intensitatVirtual) 'I:${v()}'].take(e.intensitatVirtual ? 5 : 1).join('|')}',
                );
              }
              final corba = atzar.nextInt(4);
              corbes.add(corba);
              final a = atzar.nextInt(100);
              final b = corba == 1 ? a : a + 1 + atzar.nextInt(100 - a);
              ordre('V83=$id|$corba|$a|$b');
            }
          }
        }
        expect(corbes, {0, 1, 2, 3});
        ordre('V88=0');
        await obreApp(tester, evo, seccio: 'Cicle');
        final s = sessio(tester);
        expect(s.estat.elements.length, 12);
        await tester.pumpWidget(const SizedBox());

        final formes = {
          for (final e in s.estat.elements) e: FormaLlum.de(s, e),
        };
        final total = s.durades.reduce((a, b) => a + b) * 100000;
        ordre('V88=1');
        final inici = ara;
        var instants = 0, salts = 0;
        for (var t = 0; t < total; t += 1 + atzar.nextInt(total ~/ 1500)) {
          ara = inici + t;
          evo.volta();
          instants++;
          for (final d in s.estat.dispositius) {
            for (final e in d.elements) {
              final surt = evo.dmxDe(d, e);
              final f = formes[e]!;
              final on = '${e.nom} a ${t / 1e6} s';
              expect(f.finals(t), surt, reason: on);

              // I la silueta que es dibuixa, entre punt i punt.
              final x = t / total;
              final tram = f.trams.single;
              var i = tram.indexWhere((p) => p.x > x);
              if (i < 0) i = tram.length - 1;
              final (a, b) = (tram[i - 1], tram[i]);
              final pintat =
                  a.nivell +
                  (b.nivell - a.nivell) *
                      (b.x == a.x ? 1 : (x - a.x) / (b.x - a.x));
              final nivell = e.llum(surt);
              // Just al punt d'un salt val qualsevol dels dos costats.
              if (tram.any((p) => (p.x - x).abs() * total < 200)) {
                salts++;
                continue;
              }
              expect(pintat, closeTo(nivell, 2.5), reason: on);

              // El color, on fa prou llum per veure'l.
              if (nivell < 40) continue;
              final colors = colorsTram(tram);
              var j = colors.indexWhere((p) => p.$1 > x);
              if (j < 0) j = colors.length - 1;
              final color = j == 0
                  ? colors.first.$2
                  : Color.lerp(
                      colors[j - 1].$2,
                      colors[j].$2,
                      (x - colors[j - 1].$1) /
                          (colors[j].$1 - colors[j - 1].$1),
                    )!;
              final ple = colorPle(e, surt)!;
              for (final (p, q) in [
                (color.r, ple.r),
                (color.g, ple.g),
                (color.b, ple.b),
              ]) {
                expect(
                  p * 255,
                  closeTo(q * 255, 14),
                  reason: '$on: $color $ple',
                );
              }
            }
          }
        }
        expect(instants, greaterThan(1500));
        expect(salts, lessThan(instants));
      });
    }

    test('una mica de llum fa un filet, i els pendents són rectes', () {
      PuntLlum p(double x, int n, bool quiet) =>
          (x: x, nivell: n, color: null, quiet: quiet);
      List<double> a(List<PuntLlum> t) => SiluetaLlum.alcades(t, 255);
      expect(
        a([p(0, 1, true), p(.5, 1, true), p(.6, 0, true), p(1, 0, true)]),
        [2.5, 2.5, 0, 0],
      );
      expect(
        a([p(0, 0, true), p(.1, 1, false), p(.5, 50, false), p(1, 99, true)]),
        [0, 1, 50, 99],
      );
    });

    testWidgets('sense llegir no es diu que és apagat', (tester) async {
      finestra(tester, mobil);
      await obreApp(tester, exemple(), seccio: 'Cicle');
      final s = sessio(tester);
      final e = s.estat.elements.first;
      final pas = FormaLlum.de(s, e).passos;
      final f = FormaLlum(e, s.durades, [pas[0], null, pas[2]]);
      expect(f.perLlegir.length, 3);
      expect(f.mai, isFalse);
      expect(f.nivell(0), 50);
      expect(f.nivell(450), isNull);
    });
  });

  String percent(WidgetTester tester, String nom) => tester
      .widgetList<Text>(
        find.descendant(
          of: find
              .ancestor(of: find.text(nom), matching: find.byType(Column))
              .first,
          matching: find.byType(Text),
        ),
      )
      .last
      .data!;

  // 5 escenes de 20 s, transicions de 20, 30 i 5 s.
  testWidgets('aturat, el dit mou la ratlla i no envia res', (tester) async {
    finestra(tester, mobil);
    final evo = exemple()..respon('V88=final|2');
    await obreApp(tester, evo, seccio: 'Cicle');
    final ratlla = tester.getRect(find.byKey(const Key('ratlla')));
    expect(find.text('Al 0:00'), findsOneWidget);
    expect(percent(tester, 'Foc'), '20 %');
    expect(find.text('Llums de la cova'), findsOneWidget);
    expect(find.text('Focus gran'), findsOneWidget);
    evo.rebudes.clear();

    // El cicle fa 100 s: al 50 comença l'escena 2.
    final total = sessio(tester).durades.reduce((a, b) => a + b);
    Offset on(double decimes) =>
        Offset(ratlla.left + decimes / total * ratlla.width, ratlla.top + 40);
    await tester.tapAt(on(500));
    await tester.pump();
    expect(find.text('Al 0:50'), findsOneWidget);
    expect(percent(tester, 'Foc'), '39 %');
    final silueta = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.foregroundPainter)
        .nonNulls
        .toList();
    final dit = await tester.startGesture(on(500));
    for (var i = 1; i <= 20; i++) {
      await dit.moveTo(on(500 - i * 25));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await dit.up();
    await tester.pump();
    expect(find.text('Al 0:00'), findsOneWidget);
    expect(percent(tester, 'Foc'), '20 %');
    expect(
      evo.rebudes.where((t) => t != 'V88=?'),
      isEmpty,
      reason: 'només es mira',
    );
    // Moure la ratlla no torna a calcular ni a pintar les formes.
    final despres = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.foregroundPainter)
        .nonNulls
        .toList();
    for (final (i, p) in silueta.indexed) {
      expect(despres[i].shouldRepaint(p), isFalse);
    }
  });

  testWidgets('amunt i avall, a sobre del gràfic, desplaça la pantalla', (
    tester,
  ) async {
    finestra(tester, const Size(411, 560));
    await obreApp(tester, exemple(), seccio: 'Cicle');
    final abans = tester.getRect(find.byKey(const Key('ratlla')));
    await tester.dragFrom(
      abans.topCenter + const Offset(0, 40),
      const Offset(4, -150),
    );
    await tester.pump();
    final ara = tester.getRect(find.byKey(const Key('ratlla')));
    expect(ara.top, lessThan(abans.top - 80));
    expect(find.text('Al 0:00'), findsOneWidget);
  });

  testWidgets('engegat, la ratlla és on va el cicle', (tester) async {
    finestra(tester, mobil);
    final evo = exemple()..respon('V88=final|2');
    await obreApp(tester, evo, seccio: 'Cicle');
    final ratlla = tester.getRect(find.byKey(const Key('ratlla')));
    await tester.tapAt(ratlla.center);
    await tester.pump();
    expect(find.text('Al 0:00'), findsNothing);
    evo
      ..respon('V88=1')
      ..respon('V88=2')
      ..fase = 3
      ..tempsFase = 50;
    await espera(tester);
    await espera(tester);
    expect(find.text('Al 0:45'), findsOneWidget);
    await tester.tapAt(ratlla.center);
    await tester.pump();
    expect(find.text('Al 0:45'), findsOneWidget);
  });

  testWidgets('els lectors de pantalla: nom i percentatge', (tester) async {
    finestra(tester, mobil);
    final asa = tester.ensureSemantics();
    final evo = exemple();
    evo.respon('V81=1|2|Fosc|I:2');
    await obreApp(tester, evo, seccio: 'Cicle');
    expect(find.bySemanticsLabel('Foc\n20 %'), findsOneWidget);
    expect(find.bySemanticsLabel('Fosc, 0 %'), findsOneWidget);
    asa.dispose();
  });

  testWidgets('el botó gira la pantalla; enrere la torna a posar dreta', (
    tester,
  ) async {
    finestra(tester, mobil);
    final girs = <int>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        if (c.method == 'SystemChrome.setPreferredOrientations') {
          final o = c.arguments as List;
          girs.add(o.length);
          if (o.isNotEmpty) {
            tester.view.physicalSize = o.length == 2 ? girat : mobil;
          }
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final evo = exemple()..respon('V88=final|2');
    await obreApp(tester, evo, seccio: 'Cicle');
    girs.clear();
    await tester.tap(find.byTooltip('Gira el gràfic de costat'));
    await espera(tester);
    expect(girs, [2]);
    // S'engega i s'atura sense tornar-la a posar dreta.
    await tester.tap(find.text('Engega'));
    await espera(tester);
    expect(evo.fase, 1);
    await tester.tap(find.text('Atura'));
    await espera(tester);
    expect(evo.fase, 0);
    await tester.binding.handlePopRoute();
    await espera(tester);
    expect(girs, [2, 1]);
    expect(find.text('Com canvia cada llum'), findsOneWidget);
    await tester.tap(find.byTooltip('Gira el gràfic de costat'));
    await espera(tester);
    await tester.tap(find.byTooltip('Torna a posar la pantalla dreta'));
    await espera(tester);
    expect(girs, [2, 1, 2, 1]);
    // En sortir del Cicle torna a manar el mòbil.
    await tester.binding.handlePopRoute();
    await espera(tester);
    expect(girs, [2, 1, 2, 1, 0]);
    expect(find.text('Cicle'), findsOneWidget);
    expect(evo.configurant, isTrue);
  });

  testWidgets('les etiquetes: número, temps i nom de l’escena', (tester) async {
    final poppins = FontLoader(TemaV3.lletra);
    for (final gruix in [400, 500, 600]) {
      poppins.addFont(rootBundle.load('assets/fonts/poppins_$gruix.ttf'));
    }
    await poppins.load();
    finestra(tester, mobil);
    await obreApp(tester, exemple(escenes: 6), seccio: 'Cicle');
    List<String> part(int i) => [
      for (final w in tester.widgetList<RichText>(
        find.descendant(
          of: find.byKey(ValueKey('part $i')),
          matching: find.byType(RichText),
        ),
      ))
        w.text.toPlainText(),
    ];
    // Dret hi ha poc lloc: el temps passa a sota.
    expect(part(0), ['E1', '(20 s)']);
    finestra(tester, girat);
    await espera(tester);
    expect(part(0), ['E1 (20 s)', 'Dia']);
    expect(part(1), ['20 s']);
    expect(part(2), ['E2 (20 s)', 'Capvespre']);
    // Sense nom, una sola línia; massa curta, només el que hi cap.
    expect(sessio(tester).estat.escenes[3]!.nom, isEmpty);
    expect(part(4).length, lessThan(3));
    expect(part(4).join(), isNot(contains('Escena')));
  });

  testWidgets('de costat hi caben 12 llums sense desplaçar', (tester) async {
    finestra(tester, mobil);
    final evo = EvoSimulat();
    for (final m in [
      'V84=0|2',
      for (final d in [1, 2]) ...[
        'V80=$d|${d * 12 - 11}|12|descodificador-generic-12|Aparell $d',
        for (var i = 1; i <= 6; i++) 'V81=$d|$i|Llum $d$i|I:$i',
        for (var i = 1; i <= (d == 1 ? 4 : 3); i++) 'V82=$d|$i|1|I:200',
      ],
    ]) {
      expect(evo.respon(m), isNot(contains('ERROR')), reason: m);
    }
    await obreApp(tester, evo, seccio: 'Cicle');
    finestra(tester, girat);
    tester.view.padding = const FakeViewPadding(top: 28); // l'hora i la bateria
    await espera(tester);
    final llista = tester.state<ScrollableState>(find.byType(Scrollable).last);
    expect(find.text('Llum 26'), findsOneWidget);
    expect(llista.position.maxScrollExtent, 0);
  });

  testWidgets('mòbil girat: tota la pantalla, i la ratlla no es perd', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple();
    for (var i = 1; i <= 12; i++) {
      evo.respon(
        'V80=${i + 2}|${20 + i * 12}|12|descodificador-generic-12|D$i',
      );
      evo.respon('V81=${i + 2}|1|Llum d$i|I:1');
    }
    await obreApp(tester, evo, seccio: 'Cicle');
    await tester.tapAt(
      tester.getRect(find.byKey(const Key('ratlla'))).topCenter +
          const Offset(0, 30),
    );
    await tester.pump();
    finestra(tester, girat);
    await espera(tester);
    expect(find.text('Al 0:50'), findsOneWidget);
    expect(find.text('Engega'), findsOneWidget, reason: 'a la barra');
    expect(find.text('Com canvia cada llum'), findsNothing);
    final r = tester.getRect(find.byKey(const Key('ratlla')));
    expect(r.width, greaterThan(650));
    expect(r.height, greaterThan(280));
    // Es desplacen els rengles; els números i els temps es queden.
    final nom = tester.getRect(find.text('Foc'));
    await tester.dragFrom(r.center, const Offset(0, -100));
    await tester.pump();
    expect(tester.getRect(find.text('Foc')).top, lessThan(nom.top - 50));
    expect(tester.getRect(find.byKey(const Key('ratlla'))), r);
    finestra(tester, mobil);
    await espera(tester);
    expect(find.text('Al 0:50'), findsOneWidget);
    expect(find.text('Engega'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
