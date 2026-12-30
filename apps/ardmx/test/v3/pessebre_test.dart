import 'package:ardmx/features/v3/cicle/franges.dart';
import 'package:ardmx/features/v3/cicle/quant_dura.dart';
import 'package:ardmx/features/v3/cicle/temps_cicle.dart';
import 'package:ardmx/features/v3/comu/textos.dart';
import 'package:ardmx/features/v3/dades/model.dart';
import 'package:ardmx/features/v3/dades/sessio.dart';
import 'package:ardmx/features/v3/escenes/control_element.dart';
import 'package:ardmx/features/v3/escenes/llum.dart';
import 'package:ardmx/features/v3/escenes/peces_escenes.dart';
import 'package:ardmx/features/v3/pagina_v3.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'escenes_test.dart' show exemple;
import 'evo_simulat.dart';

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

  SessioEvo sessio(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(PaginaV3)),
  ).read(sessioEvoProvider);

  Finder cercle(String nom) =>
      find.byWidgetPredicate((w) => w is CercleLlum && w.nom == nom);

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

  group('Pessebre', () {
    for (final (que, prepara) in [
      ('sense triar', <String>[]),
      ('automàtic engegat', ['V88=final|1', 'V88=1']),
      ('en pausa', ['V88=1', 'V88=2']),
      ('polsador', ['V88=final|2']),
      ('escena fixa', ['V88=final|3|3']),
      ('configurant', ['V88=final|1', 'V85=2']),
    ]) {
      testWidgets('obrir l’app no canvia res: $que', (tester) async {
        finestra(tester, mobil);
        final evo = exemple();
        prepara.forEach(evo.respon);
        final abans = v88(evo);
        evo.rebudes.clear();
        await obreApp(tester, evo);
        expect(find.text(TextosV3.queHaDeFer), findsOneWidget);
        for (final s in ['Xarxa', 'Cicle', 'Pessebre']) {
          await toca(tester, find.text(s).last);
        }
        await toca(tester, find.text('Xarxa'));
        await toca(tester, find.text('Llums de la cova'));
        expect(ordres(evo), isEmpty);
        expect(v88(evo), abans);
      });
    }

    testWidgets('hi ha quatre seccions i la primera és el Pessebre', (
      tester,
    ) async {
      finestra(tester, mobil);
      await obreApp(tester, exemple());
      expect(
        [
          for (final d in tester.widgetList<NavigationDestination>(
            find.byType(NavigationDestination),
          ))
            d.label,
        ],
        ['Pessebre', 'Xarxa', 'Escenes', 'Cicle'],
      );
      expect(find.text(TextosV3.encaraNoTriat), findsOneWidget);
    });

    testWidgets('les tres opcions es desen i es comencen a fer', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple();
      await obreApp(tester, evo);
      await toca(tester, find.text(TextosV3.cicleAutomatic));
      expect(v88(evo), startsWith('1|1|'));
      expect(evo.desat, 1);
      expect(find.text(TextosV3.cicleEnMarxa), findsOneWidget);
      expect(find.text(TextosV3.quedaDesat), findsOneWidget);
      await toca(tester, find.text('Pausa'));
      expect(evo.pausa, isTrue);
      expect(find.text(TextosV3.cicleEnPausa), findsOneWidget);
      await toca(tester, find.text('Continua'));
      expect(evo.pausa, isFalse);
      await toca(tester, find.text('Atura'));
      expect(find.text(TextosV3.cicleAturat), findsOneWidget);
      await toca(tester, find.text('Engega ara'));
      expect(evo.fase, 1);

      await toca(tester, find.text(TextosV3.cicleAmbPolsador));
      expect(evo.desat, 2);
      expect(evo.fase, 1, reason: 'acaba la volta que feia');
      await toca(tester, find.text('Atura'));
      expect(find.text(TextosV3.esperaPolsador), findsOneWidget);

      await toca(tester, find.text(TextosV3.unaEscenaFixa));
      expect(evo.desat, 3);
      expect(find.text('Escena 1 Dia'), findsOneWidget);
      expect(find.text(TextosV3.sempreAixi), findsOneWidget);
      expect(find.text('Engega ara'), findsNothing);
      await toca(tester, find.text('2 Capvespre'));
      expect(evo.desat, 4);
      expect(find.text('Escena 2 Capvespre'), findsOneWidget);
      evo.reinicia();
      expect(v88(evo), startsWith('0|0|0|0|'));
      expect(v88(evo), endsWith('|3|2|0'));
    });

    testWidgets('configurant: es veu, i el botó torna al que hi ha desat', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()
        ..respon('V88=final|1')
        ..respon('V85=2');
      await obreApp(tester, evo);
      expect(find.text(TextosV3.estasConfigurant), findsOneWidget);
      expect(find.text('Aturat a 2 Capvespre'), findsOneWidget);
      expect(find.text('Engega ara'), findsNothing);
      await toca(tester, find.text(TextosV3.tornaEnMarxa));
      expect(evo.rebudes, contains('V88=desat'));
      expect(v88(evo), startsWith('1|1|'));
      expect(find.text(TextosV3.cicleEnMarxa), findsOneWidget);
      // I ja no queda res per dir en desconnectar.
      await tester.binding.handlePopRoute();
      await espera(tester);
      expect(find.text(TextosV3.voldriesDesconnectar), findsOneWidget);
    });

    for (final (mode, text, final_) in [
      ('final|2', TextosV3.tornaEsperar, '3|0|0|0|'),
      ('final|3|3', TextosV3.tornaFixa, '0|0|0|0|'),
    ]) {
      testWidgets('configurant amb $mode: «$text»', (tester) async {
        finestra(tester, mobil);
        final evo = exemple()
          ..respon('V88=$mode')
          ..respon('V85=1');
        await obreApp(tester, evo);
        await toca(tester, find.text(text));
        expect(v88(evo), startsWith(final_));
        expect(v88(evo), endsWith('|0'));
        expect(find.text(TextosV3.estasConfigurant), findsNothing);
      });
    }

    testWidgets('triar una opció mentre es configura acaba de configurar', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V85=2');
      await obreApp(tester, evo);
      await toca(tester, find.text(TextosV3.cicleAmbPolsador));
      expect(v88(evo), '3|0|0|0|1000|2|0|0');
      evo.respon('V85=2');
      await toca(tester, find.text(TextosV3.cicleAutomatic));
      expect(v88(evo), '1|1|0|0|1000|1|0|0');
      evo.respon('V85=2');
      await espera(tester);
      await toca(tester, find.text(TextosV3.unaEscenaFixa));
      expect(v88(evo), '0|0|0|0|1000|3|2|0', reason: 'la que es veia');
    });

    testWidgets('amb una sola escena, els cicles surten desactivats', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple(escenes: 1);
      await obreApp(tester, evo);
      expect(find.text(TextosV3.calMesEscenes), findsNWidgets(2));
      expect(find.text('Engega ara'), findsNothing);
      evo.rebudes.clear();
      await toca(tester, find.text(TextosV3.cicleAutomatic));
      await toca(tester, find.text(TextosV3.cicleAmbPolsador));
      expect(ordres(evo), isEmpty);
      await toca(tester, find.text(TextosV3.unaEscenaFixa));
      expect(evo.desat, 3);
      await toca(tester, find.text('Cicle'));
      expect(find.text(TextosV3.cicleUnaEscena), findsOneWidget);
      await toca(tester, find.text('Engega'));
      expect(evo.fase, 0);
    });

    testWidgets('a la tauleta, estat i opcions de costat', (tester) async {
      finestra(tester, tauleta);
      await obreApp(tester, exemple());
      final ara = tester.getRect(find.text(TextosV3.araMateix));
      final que = tester.getRect(find.text(TextosV3.queHaDeFer));
      expect(que.left, greaterThan(ara.left + 300));
      expect((que.top - ara.top).abs(), lessThan(30));
    });

    testWidgets('si l’EVO canvia sol, es veu', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|2');
      await obreApp(tester, evo);
      expect(find.text(TextosV3.esperaPolsador), findsOneWidget);
      evo.respon('V88=1'); // algú prem el polsador
      await espera(tester);
      await espera(tester);
      expect(find.text(TextosV3.cicleEnMarxa), findsOneWidget);
    });

    testWidgets('amb el firmware 3.1 diu que cal actualitzar', (tester) async {
      finestra(tester, mobil);
      final evo = exemple(firmware: '3.1.0');
      await obreApp(tester, evo);
      expect(find.text(TextosV3.calFirmware), findsOneWidget);
      await toca(tester, find.text('Cicle'));
      expect(find.text(TextosV3.calFirmware), findsOneWidget);
      expect(evo.rebudes.where((t) => t.startsWith('V88')), isEmpty);
    });
  });

  group('en sortir d’Escenes', () {
    for (final (ordre, avis, titol, boto, despres) in [
      (
        'V88=final|1',
        null,
        TextosV3.tornaCicle,
        TextosV3.engegaCicle,
        '1|1|0|0|1000|1|0|0',
      ),
      (
        'V88=final|2',
        TextosV3.hiHaPolsador,
        TextosV3.tornaPolsador,
        TextosV3.activaPolsador,
        '3|0|0|0|1000|2|0|0',
      ),
      (
        'V88=final|3|3',
        null,
        TextosV3.vesFixa,
        TextosV3.tornaHi,
        '0|0|0|0|1000|3|3|0',
      ),
    ]) {
      for (final desDeXarxa in [false, true]) {
        testWidgets('$ordre${desDeXarxa ? ', des de la Xarxa' : ''}', (
          tester,
        ) async {
          finestra(tester, mobil);
          final evo = exemple()..respon(ordre);
          await obreApp(tester, evo);
          if (desDeXarxa) {
            await toca(tester, find.text('Xarxa'));
            await toca(tester, find.text('Llums de la cova'));
            await toca(tester, cercle('Foc'));
          } else {
            await toca(tester, find.text('Escenes'));
          }
          if (avis != null) {
            expect(find.text(avis), findsOneWidget);
            await toca(tester, find.text('Continua'));
          } else {
            expect(find.byType(AlertDialog), findsNothing);
          }
          // Amb una escena fixa, es comença per aquella.
          expect(evo.escenaVista, ordre.endsWith('|3') ? 3 : 1);
          await toca(tester, find.text('2 Capvespre'));
          expect(v88(evo), endsWith('|2'));
          await toca(
            tester,
            desDeXarxa ? find.text('Llums de la cova') : find.text('Pessebre'),
          );
          expect(find.text(titol), findsOneWidget);
          await toca(tester, find.text(boto));
          expect(v88(evo), despres);
          expect(find.byType(ControlElement), findsNothing);
        });
      }
    }

    testWidgets('el cicle en marxa avisa abans d’entrar', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=1');
      await obreApp(tester, evo);
      await toca(tester, find.text('Cicle'));
      await toca(tester, find.text('Escenes'));
      expect(find.text(TextosV3.hiHaCicle), findsOneWidget);
      await toca(tester, find.text('Cancel·la'));
      expect(evo.fase, 1);
      expect(find.text(TextosV3.comCanvia), findsOneWidget, reason: 'on era');
      await toca(tester, find.text('Escenes'));
      await toca(tester, find.text('Continua'));
      expect((evo.fase, evo.configurant), (0, true));
    });

    testWidgets('si ja es veu l’escena fixa, hi torna sense preguntar', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|3|2');
      await obreApp(tester, evo);
      await toca(tester, find.text('Escenes'));
      expect(evo.configurant, isTrue);
      await toca(tester, find.text('Pessebre'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(v88(evo), '0|0|0|0|1000|3|2|0');
      expect(find.text('Escena 2 Capvespre'), findsOneWidget);
    });

    testWidgets('sense res triat, no pregunta res', (tester) async {
      finestra(tester, mobil);
      final evo = exemple();
      await obreApp(tester, evo);
      await toca(tester, find.text('Escenes'));
      await toca(tester, find.text('2 Capvespre'));
      await toca(tester, find.text('Pessebre'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(TextosV3.estasConfigurant), findsOneWidget);
      await toca(tester, find.text(TextosV3.acabaConfigurar));
      expect(find.text(TextosV3.cicleAturat), findsOneWidget);
      expect(evo.escenaVista, 1);
    });

    testWidgets('deixar-ho parat: es veu al Pessebre, i es torna a dir en '
        'desconnectar', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=1');
      await obreApp(tester, evo);
      await toca(tester, find.text('Escenes'));
      await toca(tester, find.text('Continua'));
      await toca(tester, find.text('Pessebre'));
      await toca(tester, find.text(TextosV3.deixaParat));
      expect(find.text('Aturat a 1 Dia'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await espera(tester);
      expect(find.text(TextosV3.tornaCicle), findsOneWidget);
      expect(find.textContaining('5 minuts'), findsOneWidget);
      await toca(tester, find.text(TextosV3.engegaCicle));
      expect(evo.fase, 1);
      expect(find.byType(PaginaV3), findsNothing);
    });

    testWidgets('si ja es configurava en connectar, també s’ofereix en '
        'desconnectar', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()
        ..respon('V88=final|2')
        ..respon('V85=1');
      await obreApp(tester, evo);
      await toca(tester, find.text('Connectat'));
      await toca(tester, find.text('Desconnecta'));
      expect(find.text(TextosV3.tornaPolsador), findsOneWidget);
      await toca(tester, find.text(TextosV3.activaPolsador));
      expect(evo.mode, 2);
    });

    testWidgets('engegat des de l’app v2, sense res triat', (tester) async {
      finestra(tester, mobil);
      final evo = exemple()
        ..respon('V50=1')
        ..respon('V12=1');
      await obreApp(tester, evo);
      expect(find.text(TextosV3.cicleEnMarxa), findsOneWidget);
      await toca(tester, find.text('Escenes'));
      await toca(tester, find.text('Continua'));
      await toca(tester, find.text('Pessebre'));
      await toca(tester, find.text(TextosV3.engegaCicle));
      expect(evo.fase, 1);
    });

    testWidgets('un tall mentre es configura diu què farà l’EVO', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|3|3');
      final bluetooth = await obreApp(tester, evo);
      await toca(tester, find.text('Escenes'));
      bluetooth.cau();
      await espera(tester);
      expect(find.text(TextosV3.quedaConfigurant), findsOneWidget);
      evo.respon('V88=desat'); // han passat 5 minuts
      await toca(tester, find.text('Torna a connectar'));
      await espera(tester);
      expect(sessio(tester).fase, FaseSessio.aPunt);
    });

    testWidgets('afegir i treure escenes no perd el que hi ha desat', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|3|3');
      await obreApp(tester, evo);
      await toca(tester, find.text('Escenes'));
      await toca(tester, find.byTooltip(TextosV3.mesOpcionsEscena));
      await toca(tester, find.text(TextosV3.treuUltimaEscena));
      await toca(tester, find.text(TextosV3.treuLa));
      expect(v88(evo), endsWith('|3|1|2'), reason: 'la fixa ja no hi era');
      await toca(tester, find.text('Pessebre'));
      await toca(tester, find.text(TextosV3.tornaHi));
      expect(find.text('Escena 1 Dia'), findsOneWidget);
    });
  });

  group('Cicle', () {
    testWidgets('engega, pausa i atura; el temps avança entre respostes', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple();
      await obreApp(tester, evo, seccio: 'Cicle');
      expect(find.text('A punt per començar'), findsOneWidget);
      expect(find.text('0:00 / 1:40'), findsOneWidget);
      await toca(tester, find.text('Engega'));
      expect(evo.desat, 1, reason: 'encara no hi havia res triat');
      expect(find.text('Engegat'), findsOneWidget);
      evo
        ..fase = 2
        ..tempsFase = 25;
      await espera(tester);
      await espera(tester);
      expect(find.text('De Dia a Capvespre'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^0:2[23] / 1:40$')), findsOneWidget);
      await toca(tester, find.text('Pausa'));
      expect(find.text('En pausa'), findsOneWidget);
      expect(find.text('0:22 / 1:40'), findsOneWidget);
      await toca(tester, find.text('Atura'));
      expect(find.text('0:00 / 1:40'), findsOneWidget);
    });

    testWidgets('amb una escena fixa és una prova, i en aturar hi torna', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple()..respon('V88=final|3|2');
      await obreApp(tester, evo, seccio: 'Cicle');
      expect(find.text(TextosV3.esProva('2 Capvespre')), findsOneWidget);
      await toca(tester, find.text('Engega'));
      expect((evo.fase, evo.desat), (1, 4));
      await toca(tester, find.text('Pessebre'));
      expect(find.text(TextosV3.cicleEnMarxa), findsOneWidget);
      expect(find.text(TextosV3.esProva('2 Capvespre')), findsOneWidget);
      await toca(tester, find.text('Atura'));
      expect(v88(evo), '0|0|0|0|1000|3|2|0');
    });

    testWidgets('durades: botons, escrita i massa llarga', (tester) async {
      finestra(tester, mobil);
      final evo = exemple();
      await obreApp(tester, evo, seccio: 'Cicle');
      final mes = find.byTooltip(TextosV3.mesDurada('Dia'));
      await tester.ensureVisible(mes);
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await tester.tap(mes); // sense esperar cap resposta
      }
      await espera(tester);
      expect(evo.respon('V84=1'), r'!V84=1|Dia|250|200$');
      expect(find.text('0:00 / 1:45'), findsOneWidget);
      await toca(
        tester,
        find.byTooltip(TextosV3.menysDurada('Transició a Capvespre')),
      );
      expect(evo.respon('V84=1'), r'!V84=1|Dia|250|190$');

      await toca(tester, find.text('25 s'));
      await tester.enterText(find.byType(TextField).last, '6,55');
      await tester.pump();
      await toca(tester, find.text('Canvia'));
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'no val');
      await tester.enterText(find.byType(TextField).first, '1');
      await tester.enterText(find.byType(TextField).last, '6,5');
      await tester.pump();
      await toca(tester, find.text('Canvia'));
      expect(evo.respon('V84=1'), r'!V84=1|Dia|665|190$');
      expect(find.text('1:06,5'), findsOneWidget);

      await toca(tester, find.text('1:06,5'));
      await tester.enterText(find.byType(TextField).first, '69');
      await tester.pump();
      await toca(tester, find.text('Canvia'));
      expect(
        find.text('El cicle no pot durar més de 70 minuts.'),
        findsOneWidget,
      );
      expect(evo.respon('V84=1'), r'!V84=1|Dia|665|190$');
      expect(find.text('1:06,5'), findsOneWidget);
    });

    testWidgets('una franja per llum', (tester) async {
      finestra(tester, mobil);
      await obreApp(tester, exemple(), seccio: 'Cicle');
      expect(find.byType(FrangesCicle), findsOneWidget);
      for (final nom in ['Foc', 'Entrada', 'Focus']) {
        expect(find.text(nom), findsOneWidget);
      }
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
      final evo = exemple(escenes: 8)..respon('V88=final|3|2');
      await obreApp(tester, evo);
      finestra(tester, mida, lletra: lletra);
      await espera(tester);
      Future<void> passa() async {
        for (var i = 0; i < 8; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -200));
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
        }
      }

      await passa();
      evo.respon('V88=1');
      await espera(tester);
      await passa();
      evo.respon('V85=2');
      await espera(tester);
      await passa();
      await toca(tester, find.text('Cicle'));
      evo.respon('V88=1');
      await espera(tester);
      await passa();
      await toca(tester, find.text('Pessebre').last);
      expect(tester.takeException(), isNull);
    });
  }
}
