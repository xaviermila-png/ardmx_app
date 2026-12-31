import 'package:ardmx/core/bluetooth/bluetooth_connection_state.dart';
import 'package:ardmx/features/v3/cicle/quant_dura.dart';
import 'package:ardmx/features/v3/cicle/temps_cicle.dart';
import 'package:ardmx/features/v3/comu/tema.dart';
import 'package:ardmx/features/v3/comu/textos.dart';
import 'package:ardmx/features/v3/dades/model.dart';
import 'package:ardmx/features/v3/escenes/llum.dart';
import 'package:ardmx/features/v3/menu/menu_principal.dart';
import 'package:ardmx/features/v3/pagina_v3.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'escenes_test.dart' show exemple;
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';

void main() {
  const mobil = Size(411, 869), tauleta = Size(1180, 820);

  void finestra(WidgetTester tester, Size mida, {double lletra = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = mida;
    tester.platformDispatcher.textScaleFactorTestValue = lletra;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  Future<void> toca(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await espera(tester);
  }

  String v88(EvoSimulat evo) {
    final r = evo.respon('V88=?')!;
    return r.substring(5, r.length - 1);
  }

  /// Els missatges que han arribat i no són preguntes.
  Iterable<String> ordres(EvoSimulat evo) => evo.rebudes.where(
    (t) =>
        t.startsWith('V88=') && t != 'V88=?' ||
        t.startsWith('V85=') ||
        t.startsWith('V84=') && t.split('|').length > 1 ||
        RegExp(r'^V(9|1[0-3]|50|09)=[^?]').hasMatch(t),
  );

  Finder boto(String text) =>
      find.byWidgetPredicate((w) => w is BotoMenu && w.text == text);
  bool triat(WidgetTester tester, String text) =>
      tester.widget<BotoMenu>(boto(text)).triat;
  Finder titol(String text) =>
      find.descendant(of: find.byType(AppBar), matching: find.text(text));
  Future<void> enrere(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await espera(tester);
  }

  group('Menú Principal', () {
    for (final (que, prepara) in [
      ('sense triar', <String>[]),
      ('automàtic engegat', ['V88=final|1', 'V88=1']),
      ('en pausa', ['V88=1', 'V88=2']),
      ('manual', ['V88=final|2']),
      ('escena fixa', ['V88=final|3|3']),
    ]) {
      testWidgets('obrir l’app no canvia res: $que', (tester) async {
        finestra(tester, mobil);
        final evo = exemple();
        prepara.forEach(evo.respon);
        final abans = v88(evo);
        evo.rebudes.clear();
        await obreApp(tester, evo);
        await espera(tester);
        expect(titol('Menú Principal'), findsOneWidget);
        expect(ordres(evo), isEmpty);
        expect(v88(evo), abans);
      });
    }

    testWidgets('sense res triat, ho diu i cap botó surt marcat', (
      tester,
    ) async {
      finestra(tester, mobil);
      await obreApp(tester, exemple());
      expect(find.text(TextosV3.triaQueFa), findsOneWidget);
      expect(
        tester.widgetList<BotoMenu>(find.byType(BotoMenu)).map((b) => b.text),
        ['1', '2', '3', 'Automàtic', 'Manual', 'Configuració'],
      );
      expect(
        tester
            .widgetList<BotoMenu>(find.byType(BotoMenu))
            .where((b) => b.triat),
        isEmpty,
      );
    });

    testWidgets('triar es desa, es fa i surt marcat', (tester) async {
      finestra(tester, mobil);
      final evo = exemple();
      await obreApp(tester, evo);
      await toca(tester, boto('Automàtic'));
      expect((evo.desat, evo.fase), (1, 1));
      expect(triat(tester, 'Automàtic'), isTrue);
      expect(find.byType(BarraCicle), findsOneWidget);
      expect(find.text('1:40'), findsOneWidget);
      evo
        ..fase = 2
        ..tempsFase = 20;
      await espera(tester);
      await espera(tester);
      expect(find.text('De Dia a Capvespre'), findsOneWidget);

      await toca(tester, boto('Manual'));
      expect((evo.desat, evo.fase), (2, 0), reason: 'el cicle s’atura');
      expect(v88(evo), startsWith('3|'));
      expect(triat(tester, 'Automàtic'), isFalse);
      expect(triat(tester, 'Manual'), isTrue);
      expect(find.byType(BarraCicle), findsNothing);
      expect(find.text(TextosV3.esperaAlgu), findsOneWidget);
      await toca(tester, find.text('Engega ara'));
      expect((evo.desat, evo.fase), (2, 1));
      expect(find.byType(BarraCicle), findsOneWidget);

      await toca(tester, boto('3'));
      expect((evo.desat, evo.fase), (5, 0));
      expect(triat(tester, '3'), isTrue);
      expect(find.text('Escena 3'), findsOneWidget);
      expect(find.text(TextosV3.sempreAixi), findsOneWidget);
      evo.reinicia();
      expect(v88(evo), endsWith('|3|3|0'));
    });

    testWidgets('si l’EVO canvia sol, es veu', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|2');
      await obreApp(tester, evo);
      expect(find.byType(BarraCicle), findsNothing);
      evo.respon('V88=1'); // algú prem el polsador
      await espera(tester);
      await espera(tester);
      expect(find.byType(BarraCicle), findsOneWidget);
    });

    testWidgets('si es queda en pausa, es pot continuar', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()
        ..respon('V88=1')
        ..respon('V88=2');
      await obreApp(tester, evo);
      await toca(tester, find.text('Continua'));
      expect((evo.fase, evo.pausa), (1, false));
    });

    testWidgets('amb una sola escena, Automàtic i Manual no es poden triar', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple(escenes: 1);
      await obreApp(tester, evo);
      evo.rebudes.clear();
      await toca(tester, boto('Automàtic'));
      await toca(tester, boto('Manual'));
      expect(ordres(evo), isEmpty);
      await toca(tester, boto('1'));
      expect(evo.desat, 3);
    });

    testWidgets('vuit escenes, quatre per fila', (tester) async {
      finestra(tester, mobil);
      await obreApp(tester, exemple(escenes: 8));
      double y(String b) => tester.getTopLeft(boto(b)).dy;
      expect(y('4'), y('1'));
      expect(y('5'), greaterThan(y('1')));
      expect(y('8'), y('5'));
      expect(y('Automàtic'), y('Configuració'));
    });

    testWidgets('el volum', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|1');
      await obreApp(tester, evo);
      expect(find.text('Volum 20'), findsOneWidget);
      expect(find.text('Cançó: cap'), findsOneWidget);
      final r = tester.getRect(find.byType(Slider));
      await tester.dragFrom(r.center, const Offset(400, 0));
      await espera(tester);
      expect(find.text('Volum 30'), findsOneWidget);
      expect(evo.respon('V16=?'), r'!V16=30.00$');
      expect(evo.configurant, isFalse);
    });

    testWidgets('enrere torna a la connexió sense desconnectar, i s’hi pot '
        'tornar', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|1');
      final abans = v88(evo);
      final bluetooth = await obreApp(tester, evo);
      await toca(tester, find.byTooltip('Enrere'));
      expect(find.byType(PaginaV3), findsNothing);
      expect(bluetooth.state.status, BluetoothConnectionStatus.connected);
      expect(v88(evo), abans);
      await toca(tester, find.text('Menú'));
      expect(titol('Menú Principal'), findsOneWidget);
    });

    testWidgets('Sortir desconnecta i tanca', (tester) async {
      finestra(tester, mobil);
      final crides = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (c) async {
          crides.add(c.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final bluetooth = await obreApp(tester, exemple());
      await toca(tester, find.byTooltip('Sortir'));
      expect(bluetooth.state.status, BluetoothConnectionStatus.disconnected);
      expect(crides, contains('SystemNavigator.pop'));
    });
  });

  group('Configuració', () {
    for (final (ordre, text, configurant, despres) in [
      ('final|1', 'Automàtic', 1, '1|1|0|0|1000|1|0|0'),
      ('final|2', 'Manual', 1, '3|0|0|0|1000|2|0|0'),
      ('final|3|2', 'Escena 2 Capvespre', 2, '0|0|0|0|1000|3|2|0'),
    ]) {
      testWidgets('amb $text: configura, i en tornar hi segueix', (
        tester,
      ) async {
        finestra(tester, mobil);
        final evo = exemple()..respon('V88=$ordre');
        if (ordre == 'final|1') evo.respon('V88=1');
        await obreApp(tester, evo);
        await toca(tester, boto('Configuració'));
        expect(titol('Configuració'), findsOneWidget);
        expect(evo.configurant, isTrue);
        expect(evo.escenaVista, configurant);
        expect(find.textContaining('segueix en $text.'), findsOneWidget);
        for (final p in [
          'Escenes',
          'Cicle',
          'Aparells',
          'Eines',
          'Paràmetres',
        ]) {
          await toca(tester, find.text(p));
          expect(titol(p), findsOneWidget);
          expect(evo.configurant, isTrue, reason: p);
          expect(find.byTooltip('Sortir'), findsNothing);
          if (p.length.isEven) {
            await enrere(tester);
          } else {
            await toca(tester, find.byTooltip('Enrere'));
          }
          expect(titol('Configuració'), findsOneWidget);
          expect(evo.configurant, isTrue);
        }
        await enrere(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(titol('Menú Principal'), findsOneWidget);
        expect(v88(evo), despres);
      });
    }

    testWidgets('comença per l’escena que es veu', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|1');
      evo.respon('V88=1');
      await obreApp(tester, evo);
      evo
        ..fase = 3
        ..tempsFase = 10;
      await toca(tester, boto('Configuració'));
      expect(evo.escenaVista, 2);
    });

    testWidgets('si l’EVO ja es configurava, s’obre Configuració', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()
        ..respon('V88=final|2')
        ..respon('V85=2');
      await obreApp(tester, evo);
      expect(titol('Configuració'), findsOneWidget);
      await enrere(tester);
      expect(v88(evo), '3|0|0|0|1000|2|0|0');
    });

    testWidgets('un tall: si encara configura, s’hi queda; si no, al menú', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|3|3');
      final bluetooth = await obreApp(tester, evo, seccio: 'Escenes');
      bluetooth.cau();
      await espera(tester);
      expect(find.text(TextosV3.quedaConfigurant), findsOneWidget);
      await toca(tester, find.text('Torna a connectar'));
      expect(titol('Escenes'), findsOneWidget);
      bluetooth.cau();
      await espera(tester);
      evo.respon('V88=desat'); // han passat 5 minuts
      await toca(tester, find.text('Torna a connectar'));
      expect(titol('Menú Principal'), findsOneWidget);
      expect(evo.configurant, isFalse);
    });

    testWidgets('si no es pot entrar, es queda al menú i ho diu', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple();
      await obreApp(tester, evo);
      evo.perd = 1000;
      await tester.tap(boto('Configuració'));
      for (var i = 0; i < 30; i++) {
        await espera(tester);
      }
      expect(titol('Menú Principal'), findsOneWidget);
      evo.perd = 0;
      await espera(tester);
      await toca(tester, boto('Configuració'));
      expect(titol('Configuració'), findsOneWidget);
    });
  });

  group('Eines', () {
    testWidgets('copiar i bescanviar, amb confirmació', (tester) async {
      finestra(tester, mobil);
      final evo = exemple();
      await obreApp(tester, evo, seccio: 'Eines');
      final copia = find.byKey(const Key('copia'));
      Finder dins(Finder pare, Finder f) =>
          find.descendant(of: pare, matching: f);
      await toca(tester, dins(copia, find.byType(FilledButton)));
      await toca(tester, find.text('Cancel·la'));
      expect(evo.respon('V82=1|1|2'), r'!V82=1|1|2|I:100$');
      await toca(tester, dins(copia, find.byType(FilledButton)));
      expect(find.text('Vols copiar «1 Dia» a «2 Capvespre»?'), findsOneWidget);
      await toca(tester, find.widgetWithText(FilledButton, 'Copia').last);
      expect(evo.respon('V82=1|1|2'), r'!V82=1|1|2|I:50$');
      final b = find.byKey(const Key('bescanvia'));
      await toca(tester, dins(b, find.byType(DropdownButton<int>)).last);
      await toca(tester, find.text('Escena 3').last);
      await toca(tester, dins(b, find.byType(FilledButton)));
      await toca(tester, find.widgetWithText(FilledButton, 'Bescanvia').last);
      expect(evo.respon('V82=1|1|1'), r'!V82=1|1|1|I:150$');
      expect(evo.respon('V84=3'), r'!V84=3|Dia|50|50$');
      expect(evo.configurant, isTrue);
    });
  });

  group('Paràmetres', () {
    testWidgets('noms, cançó, PIN i reset', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|2');
      await obreApp(tester, evo, seccio: 'Paràmetres');
      final nom = find.byType(TextField).first;
      await tester.enterText(nom, 'Betlem');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await espera(tester);
      expect(evo.pessebre, 'Betlem');
      await toca(tester, find.text('3'));
      expect(evo.canco, 3);
      final llista = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('pin')),
        200,
        scrollable: llista,
      );
      await tester.enterText(find.byKey(const Key('pin')), '12345');
      await espera(tester);
      await toca(tester, find.widgetWithText(OutlinedButton, 'Posa el PIN'));
      expect(evo.pin, '1234');
      expect(find.text(TextosV3.pinAmb), findsOneWidget);
      await toca(tester, find.text('Treu el PIN'));
      expect(evo.pin, '');
      await tester.scrollUntilVisible(
        find.widgetWithText(OutlinedButton, TextosV3.resetBoto),
        200,
        scrollable: llista,
      );
      await toca(
        tester,
        find.widgetWithText(OutlinedButton, TextosV3.resetBoto),
      );
      await toca(tester, find.text('Cancel·la'));
      expect(evo.resets, 0);
      await toca(
        tester,
        find.widgetWithText(OutlinedButton, TextosV3.resetBoto),
      );
      await toca(tester, find.text(TextosV3.resetBoto).last);
      await espera(tester);
      expect(evo.resets, 1);
      expect(titol('Paràmetres'), findsOneWidget);
      await enrere(tester);
      await enrere(tester);
      expect(find.text('Manual'), findsNWidgets(2));
    });

    for (final (lletra, alCostat) in [(1.0, true), (2.0, false)]) {
      testWidgets('els botons de les targetes, amb la lletra a $lletra', (
        tester,
      ) async {
        final poppins = FontLoader(TemaV3.lletra);
        for (final gruix in [400, 500, 600]) {
          poppins.addFont(rootBundle.load('assets/fonts/poppins_$gruix.ttf'));
        }
        await poppins.load();
        finestra(tester, mobil, lletra: lletra);
        final evo = exemple()..respon('V88=final|2');
        await obreApp(tester, evo, seccio: 'Paràmetres');
        for (final (camp, text) in [
          ('nomBluetooth', 'Canvia el nom'),
          ('pin', 'Posa el PIN'),
        ]) {
          final boto = find.widgetWithText(OutlinedButton, text);
          await tester.scrollUntilVisible(
            boto,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          final zona = tester.getRect(boto);
          final vist = tester.getRect(
            find.descendant(of: boto, matching: find.byType(Material)),
          );
          final casella = tester.getRect(find.byKey(Key(camp)));
          expect(zona.height, greaterThanOrEqualTo(48));
          if (alCostat) {
            expect(vist.height, 40);
            expect(vist.left, greaterThan(casella.right));
            expect(vist.center.dy, closeTo(casella.center.dy, 1));
          } else {
            expect(vist.top, greaterThan(casella.bottom));
            expect(vist.right, closeTo(casella.right, 1));
          }
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('el nom Bluetooth: reinicia i s’ha de tornar a connectar', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|2');
      await obreApp(tester, evo, seccio: 'Paràmetres');
      await tester.scrollUntilVisible(
        find.byKey(const Key('nomBluetooth')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byKey(const Key('nomBluetooth')), 'CO VÀ1');
      await espera(tester);
      await toca(tester, find.widgetWithText(OutlinedButton, 'Canvia el nom'));
      await toca(tester, find.text('Canvia'));
      await espera(tester);
      expect(evo.nomBluetooth, 'COV1');
      expect(find.text(TextosV3.reiniciant), findsOneWidget);
      await toca(tester, find.text('Torna a connectar'));
      expect(titol('Menú Principal'), findsOneWidget);
    });
  });

  group('Cicle', () {
    testWidgets('provar-lo deixa de configurar; en aturar-lo, hi torna', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|3|2');
      await obreApp(tester, evo, seccio: 'Cicle');
      expect(find.text(TextosV3.esProva), findsOneWidget);
      expect(find.text('0:00 / 1:40'), findsOneWidget);
      await toca(tester, find.text('Engega'));
      expect((evo.fase, evo.desat, evo.configurant), (1, 4, false));
      evo
        ..fase = 2
        ..tempsFase = 25;
      await espera(tester);
      await espera(tester);
      expect(find.text('De Dia a Capvespre'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^0:2[23] / 1:40$')), findsOneWidget);
      await toca(tester, find.text('Pausa'));
      expect(evo.pausa, isTrue);
      expect(find.text('0:22 / 1:40'), findsOneWidget);
      await toca(tester, find.text('Atura'));
      expect((evo.configurant, evo.escenaVista), (true, 2));
      expect(find.text('0:00 / 1:40'), findsOneWidget);
    });

    testWidgets('sortir-ne mentre es prova torna a configurar', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|2');
      await obreApp(tester, evo, seccio: 'Cicle');
      await toca(tester, find.text('Engega'));
      await enrere(tester);
      expect(titol('Configuració'), findsOneWidget);
      expect((evo.fase, evo.configurant), (0, true));
      await enrere(tester);
      expect(v88(evo), '3|0|0|0|1000|2|0|0');
    });

    testWidgets('en Manual, quan la volta s’acaba torna a configurar', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|2');
      await obreApp(tester, evo, seccio: 'Cicle');
      await toca(tester, find.text('Engega'));
      evo.respon('V88=0');
      await espera(tester);
      await espera(tester);
      expect(evo.configurant, isTrue);
    });

    for (final (nom, mida) in [
      ('dret', mobil),
      ('de costat', const Size(869, 411)),
    ]) {
      testWidgets('durades, des de la barra: $nom', (tester) async {
        finestra(tester, mobil);
        final evo = exemple();
        await obreApp(tester, evo, seccio: 'Cicle');
        finestra(tester, mida);
        await espera(tester);
        Finder part(int i) => find.byKey(ValueKey('part $i'));
        final escriu = find.byKey(const Key('escriuDurada'));
        String durada() => tester
            .widget<Text>(
              find.descendant(of: escriu, matching: find.byType(Text)),
            )
            .data!;

        await tester.tap(part(0));
        await espera(tester);
        expect(durada(), '20 s');
        for (var i = 0; i < 5; i++) {
          // Sense esperar cap resposta.
          await tester.tap(find.byTooltip(TextosV3.mesDurada('Dia')));
        }
        await espera(tester);
        expect(evo.respon('V84=1'), r'!V84=1|Dia|250|200$');
        expect(durada(), '25 s');

        // Les fletxes passen a la part del costat, i de l'última a la primera.
        await tester.tap(find.byTooltip(TextosV3.partSeguent));
        await espera(tester);
        await tester.tap(
          find.byTooltip(TextosV3.menysDurada('Transició a Capvespre')),
        );
        await espera(tester);
        expect(evo.respon('V84=1'), r'!V84=1|Dia|250|190$');
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.byTooltip(TextosV3.partAnterior));
          await tester.pump();
        }
        expect(find.text('Transició a Dia'), findsOneWidget);
        await tester.tap(find.byTooltip(TextosV3.partSeguent));
        await tester.pump();

        await tester.tap(escriu);
        await espera(tester);
        await tester.enterText(find.byType(TextField).last, '6,55');
        await tester.pump();
        await toca(tester, find.text('Canvia'));
        expect(find.byType(AlertDialog), findsOneWidget, reason: 'no val');
        await tester.enterText(find.byType(TextField).first, '1');
        await tester.enterText(find.byType(TextField).last, '6,5');
        await tester.pump();
        await toca(tester, find.text('Canvia'));
        expect(evo.respon('V84=1'), r'!V84=1|Dia|665|190$');
        expect(durada(), '1:06,5');

        // Si no pot ser, el menú es tanca i es veu per què.
        await tester.tap(escriu);
        await espera(tester);
        await tester.enterText(find.byType(TextField).first, '69');
        await tester.pump();
        await toca(tester, find.text('Canvia'));
        expect(
          find.text('El cicle no pot durar més de 70 minuts.'),
          findsOneWidget,
        );
        expect(escriu, findsNothing);
        expect(evo.respon('V84=1'), r'!V84=1|Dia|665|190$');

        await tester.tap(part(3));
        await espera(tester);
        expect(find.text('Transició a Escena 3'), findsOneWidget);
        await enrere(tester);
        expect(escriu, findsNothing);
        expect(titol('Cicle'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('sense cap llum, les durades també es poden canviar', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = EvoSimulat()..respon('V84=0|2');
      await obreApp(tester, evo, seccio: 'Cicle');
      expect(find.text(TextosV3.capLlum), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('part 2')));
      await espera(tester);
      expect(find.byKey(const Key('escriuDurada')), findsOneWidget);
    });
  });

  group('càlculs', () {
    EstatCicle c(
      int fase,
      int temps, {
      MarxaCicle marxa = MarxaCicle.engegat,
      QueHaDeFer desat = QueHaDeFer.automatic,
    }) => EstatCicle(marxa: marxa, fase: fase, tempsFase: temps, desat: desat);
    const d = [50, 300, 50, 100];

    test('el temps avança com a l’EVO', () {
      expect(avanca(c(1, 0), d, 0), (fase: 1, temps: 0));
      expect(avanca(c(1, 45), d, 10), (fase: 2, temps: 55));
      expect(avanca(c(2, 299), d, 52), (fase: 4, temps: 401));
      expect(avanca(c(4, 95), d, 10), (fase: 1, temps: 5));
      expect(avanca(c(4, 95, desat: QueHaDeFer.polsador), d, 10), (
        fase: 4,
        temps: 500,
      ));
      expect(avanca(c(2, 30, marxa: MarxaCicle.pausa), d, 99), (
        fase: 2,
        temps: 80,
      ));
      expect(avanca(c(2, 400, marxa: MarxaCicle.pausa), d, 0), (
        fase: 2,
        temps: 350,
      ));
      expect(avanca(const EstatCicle(), d, 10), (fase: 0, temps: 0));
      expect(avanca(c(3, 10), const [], 10).fase, 3);
    });

    test('durades', () {
      expect(llegeixDurada('', '6,5'), 65);
      expect(llegeixDurada('1', '30'), 900);
      expect(llegeixDurada('0', '90'), 900);
      expect(llegeixDurada('2', ''), 1200);
      expect(llegeixDurada('70', '0'), 42000);
      expect(llegeixDurada('70', '0,1'), isNull);
      expect(llegeixDurada('0', '0'), isNull);
      expect(llegeixDurada('0', '0.1'), 1);
      expect(llegeixDurada('-1', '90'), isNull);
      expect(llegeixDurada('x', '1'), isNull);
      expect([1, 9, 10, 15, 200].map(duradaMes), [2, 10, 20, 25, 210]);
      expect([2, 10, 15, 20, 200].map(duradaMenys), [1, 9, 10, 10, 190]);
      expect([1, 65, 200, 600, 665].map(textDuradaCurta), [
        '0,1 s',
        '6,5 s',
        '20 s',
        '1:00',
        '1:06,5',
      ]);
      expect(rellotge(955), '1:35');
    });
  });

  // Un text que no hi cap fa fallar la prova.
  for (final (nom, mida, lletra) in [
    ('mòbil petit', const Size(320, 568), 1.0),
    ('mòbil petit amb lletra doble', const Size(320, 568), 2.0),
    ('Note10+ amb lletra doble', mobil, 2.0),
    ('Note10+ girat', const Size(869, 411), 1.3),
    ('tauleta amb lletra doble', tauleta, 2.0),
    ('tauleta justa', const Size(840, 480), 1.5),
  ]) {
    testWidgets('hi cap tot: $nom', (tester) async {
      finestra(tester, mobil);
      final evo = exemple(escenes: 8)..respon('V88=final|2');
      await obreApp(tester, evo);
      finestra(tester, mida, lletra: lletra);
      await espera(tester);
      Future<void> passa() async {
        for (var i = 0; i < 8; i++) {
          final r = tester.getRect(find.byType(Scrollable).last);
          await tester.dragFrom(
            Offset(r.left + 6, r.center.dy),
            const Offset(0, -200),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
        }
      }

      await passa();
      for (final ordre in ['1', '2', 'final|3|2']) {
        evo.respon('V88=$ordre');
        await espera(tester);
        await espera(tester);
        expect(tester.takeException(), isNull);
      }
      for (final p in ['Eines', 'Paràmetres', 'Cicle']) {
        await vesA(tester, p);
        await passa();
      }
      await vesA(tester, 'Eines');
      await vesA(tester, 'Cicle'); // torna a ser a dalt de tot
      final part = find.byKey(const ValueKey('part 1'));
      await tester.scrollUntilVisible(
        part,
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await Scrollable.ensureVisible(tester.element(part), alignment: .5);
      await tester.pump();
      await tester.tap(part);
      await espera(tester);
      expect(find.byKey(const Key('escriuDurada')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
