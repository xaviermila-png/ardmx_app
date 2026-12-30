import 'package:ardmx/features/v3/comu/tema.dart';
import 'package:ardmx/features/v3/comu/textos.dart';
import 'package:ardmx/features/v3/dades/sessio.dart';
import 'package:ardmx/features/v3/escenes/control_element.dart';
import 'package:ardmx/features/v3/escenes/peces_escenes.dart';
import 'package:ardmx/features/v3/pagina_v3.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'evo_simulat.dart';

EvoSimulat exemple({int escenes = 3, String firmware = '3.2.0'}) {
  final evo = EvoSimulat(firmware: firmware);
  for (final m in [
    'V84=0|$escenes',
    'V84=1|Dia|200|200',
    'V84=2|Capvespre|200|300',
    'V80=1|1|12|descodificador-generic-12|Llums de la cova',
    'V81=1|1|Foc|I:1',
    'V81=1|4|Entrada|R:4|G:5|B:6',
    'V80=2|13|8|focus-generic-rgbw-8|Focus gran',
    'V81=2|1|Focus|I:1|R:2|G:3|B:4|W:5|E:6|X:7|X:8',
    for (var s = 1; s <= 3; s++) ...[
      'V82=1|1|$s|I:${s * 50}',
      'V82=1|4|$s|R:255|G:${s * 40}|B:0|I:${s * 60}',
      'V79=13|$s|255|10|20|30|40|0|7|8',
    ],
    'V83=1|4|1|3|20|80',
  ]) {
    expect(evo.respon(m), isNot(contains('ERROR')), reason: m);
  }
  return evo;
}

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
  Finder lliscant(String nom) => find.descendant(
    of: find.byWidgetPredicate((w) => w is Lliscant && w.nom == nom),
    matching: find.byType(Slider),
  );

  /// Mou un control fins a [p] per cent.
  Future<void> mou(WidgetTester tester, Finder f, double p) async {
    await tester.ensureVisible(f);
    await tester.pump();
    final r = tester.getRect(f);
    const marge = 10.0;
    await tester.tapAt(
      Offset(r.left + marge + (r.width - 2 * marge) * p / 100, r.center.dy),
    );
    await espera(tester);
  }

  Future<void> amunt(WidgetTester tester) async {
    final r = tester.getRect(find.byType(ListView).last);
    await tester.dragFrom(
      Offset(r.left + 6, r.center.dy),
      const Offset(0, 3000),
    );
    await espera(tester);
  }

  Iterable<String> rebudes(EvoSimulat evo, String inici) =>
      evo.rebudes.where((t) => t.startsWith(inici));

  testWidgets(
    'triar una escena l’ensenya, i la intensitat es mou a la llista',
    (tester) async {
      finestra(tester, mobil);
      final evo = exemple();
      await obreApp(tester, evo, seccio: 'Xarxa');
      await toca(tester, find.text('Escenes'));
      expect(evo.escenaVista, 1);
      expect(find.text('Escena 3'), findsOneWidget);
      await toca(tester, find.text('2 Capvespre'));
      expect(evo.escenaVista, 2);
      expect(find.text('39 %'), findsOneWidget); // Foc: 100 de 255
      expect(find.text('(canal 1)'), findsOneWidget);
      expect(find.text('(canals 4 a 6)'), findsOneWidget);
      expect(find.text('(canals 13 a 20)'), findsOneWidget);
      await mou(tester, lliscant('Foc'), 100);
      expect(evo.respon('V82=1|1|2'), r'!V82=1|1|2|I:255$');
      expect(evo.respon('V82=1|1|1'), r'!V82=1|1|1|I:50$');
      // La intensitat no toca mai el color, ni a zero.
      await mou(tester, lliscant('Entrada'), 0);
      expect(evo.respon('V82=1|4|2'), r'!V82=1|4|2|R:255|G:80|B:0|I:0$');
      // Al focus de 8 canals es mou el canal d'intensitat de debò.
      await mou(tester, lliscant('Focus'), 0);
      expect(
        evo.respon('V82=2|1|2'),
        r'!V82=2|1|2|I:0|R:10|G:20|B:30|W:40|E:0|X:7|X:8$',
      );
    },
  );

  testWidgets('els canals de tres xifres caben al costat del nom', (
    tester,
  ) async {
    final lletra = FontLoader(TemaV3.lletra);
    for (final gruix in [400, 500, 600]) {
      lletra.addFont(rootBundle.load('assets/fonts/poppins_$gruix.ttf'));
    }
    await lletra.load();
    finestra(tester, mobil);
    final evo = EvoSimulat();
    for (final m in [
      'V80=1|499|12|descodificador-generic-12|Lluny',
      'V81=1|1|Pobla de claram|R:1|G:2|B:3',
      'V81=1|4|Vermell i molts|R:4|G:5|B:6',
      'V82=1|1|1|I:255',
      'V82=1|4|1|I:255',
    ]) {
      expect(evo.respon(m), isNot(contains('ERROR')), reason: m);
    }
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Escenes'));
    expect(find.text('100 %'), findsNWidgets(2));
    for (final (nom, canals) in [
      ('Pobla de claram', '(canals 499 a 501)'),
      ('Vermell i molts', '(canals 502 a 504)'),
    ]) {
      expect(
        tester.getCenter(find.text(canals)).dy,
        closeTo(tester.getCenter(find.text(nom)).dy, 3),
      );
    }
  });

  testWidgets('el control: roda, colors preparats, blanc i més opcions', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple();
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Escenes'));
    await toca(tester, cercle('Entrada'));
    expect(find.text('Tira RGB'), findsOneWidget);
    expect(find.text('canals 4 a 6'), findsOneWidget);
    // A dalt de tot, el vermell pur. La intensitat no canvia.
    final roda = tester.getRect(find.byKey(const Key('roda')));
    await tester.tapAt(roda.topCenter + const Offset(0, .5));
    await espera(tester);
    expect(
      evo.respon('V82=1|4|1'),
      matches(RegExp(r'R:255\|G:[01]\|B:[01]\|I:60\$')),
    );
    // Arrossegant, el dit és de la roda i no de la pantalla.
    await tester.dragFrom(roda.center, const Offset(0, 100));
    await espera(tester);
    expect(tester.getRect(find.byKey(const Key('roda'))), roda);
    expect(
      evo.respon('V82=1|4|1'),
      matches(RegExp(r'R:\d\d\|G:255\|B:255\|I:60\$')),
    );
    await toca(tester, find.text('Nit'));
    expect(evo.respon('V82=1|4|1'), r'!V82=1|4|1|R:0|G:17|B:255|I:60$');
    // Enrere torna a la llista.
    await amunt(tester);
    await toca(tester, find.text('Tots els llums'));
    expect(find.byType(ControlElement), findsNothing);

    await toca(tester, cercle('Focus'));
    expect(find.text('Focus RGBW'), findsOneWidget);
    // El dispositiu comença al 13.
    expect(find.text('canals 13 a 20'), findsOneWidget);
    await mou(tester, lliscant('Blanc'), 100);
    await toca(tester, find.text('Més opcions').last);
    // Dues X: cadascuna ha d'anar al seu canal.
    await mou(tester, lliscant('Canal 8, no determinat'), 100);
    expect(
      evo.respon('V82=2|1|1'),
      r'!V82=2|1|1|I:255|R:10|G:20|B:30|W:255|E:0|X:7|X:255$',
    );
    expect(find.textContaining('Al DMX surt: intensitat 255'), findsOneWidget);
  });

  testWidgets('en arrossegar, l’EVO acaba amb l’últim valor', (tester) async {
    finestra(tester, mobil);
    final evo = exemple()..retard = const Duration(milliseconds: 30);
    await obreApp(tester, evo, seccio: 'Xarxa');
    await espera(tester);
    await toca(tester, find.text('Escenes'));
    await espera(tester);
    evo
      ..rebudes.clear()
      ..maximEnCurs = 0;
    final r = tester.getRect(lliscant('Foc'));
    final dit = await tester.startGesture(r.centerLeft + const Offset(15, 0));
    for (var i = 0; i < 40; i++) {
      await dit.moveBy(const Offset(5, 0));
      await tester.pump(const Duration(milliseconds: 5));
    }
    await dit.up();
    await espera(tester);
    final enviats = rebudes(evo, 'V82=1|1|1|I:').toList();
    expect(enviats.length, inInclusiveRange(3, 15));
    expect(evo.maximEnCurs, 1);
    final v = sessio(
      tester,
    ).estat.valors[(element: (dispositiu: 1, element: 1), escena: 1)]!;
    expect(evo.respon('V82=1|1|1'), '!V82=1|1|1|I:${v.valors.single}\$');
    expect(enviats.last, 'V82=1|1|1|I:${v.valors.single}');
  });

  testWidgets('la transició', (tester) async {
    finestra(tester, mobil);
    final evo = exemple();
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Escenes'));
    await toca(tester, cercle('Entrada'));
    String tr(int s) => evo.respon('V83=1|4|$s')!;
    expect(find.text('Cap a 2 Capvespre'), findsOneWidget);
    expect(find.text('dura 20 s'), findsOneWidget);
    expect(find.text('als 4 s'), findsOneWidget);
    expect(find.text('als 16 s'), findsOneWidget);
    expect(find.byType(FranjaTransicio), findsOneWidget);
    // El començament empeny el final.
    await mou(tester, lliscant('Comença'), 90);
    expect(tr(1), r'!V83=1|4|1|3|90|90$');
    await mou(tester, lliscant('Acaba'), 50);
    expect(tr(1), r'!V83=1|4|1|3|50|50$');
    await mou(tester, lliscant('Comença'), 10);
    await toca(tester, find.text('Salt'));
    expect(tr(1), r'!V83=1|4|1|1|30|30$');
    expect(lliscant('Acaba'), findsNothing);
    await mou(tester, lliscant('Canvia de cop'), 75);
    expect(tr(1), r'!V83=1|4|1|1|75|75$');
    // De Salt a una altra, torna a ser sencera.
    await toca(tester, find.text('In suau'));
    expect(tr(1), r'!V83=1|4|1|2|0|100$');
    // L'última va cap a la primera.
    await amunt(tester);
    await toca(tester, find.text('Escena 3'));
    expect(find.text('Cap a 1 Dia'), findsOneWidget);
    // Igual a totes dues: no canvia.
    await amunt(tester);
    await toca(tester, find.text('Tots els llums'));
    await toca(tester, cercle('Focus'));
    expect(find.text(TextosV3.noCanvia), findsOneWidget);
    expect(find.byType(FranjaTransicio), findsNothing);
  });

  testWidgets('afegir copiant, canviar el nom, treure i recuperar', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple();
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Escenes'));
    evo.respon('V83=1|4|3|2|10|60');
    await toca(tester, find.byTooltip('Afegeix una escena'));
    // Encara no n'hi ha hagut mai cap: res per recuperar.
    expect(find.text('Recupera la que hi havia'), findsNothing);
    await toca(tester, find.text('Copia l’escena anterior'));
    expect(evo.respon('V84=?'), r'!V84=0|4|8$');
    expect(evo.escenaVista, 4);
    expect(sessio(tester).escena, 4);
    for (final e in ['1|1', '1|4', '2|1']) {
      expect(
        evo.respon('V82=$e|4')!.replaceFirst('$e|4', '$e|3'),
        evo.respon('V82=$e|3'),
      );
    }
    await toca(tester, find.byTooltip('Canvia el nom de l’escena'));
    await tester.enterText(find.byType(TextField), 'Matinada');
    await toca(tester, find.text('Canvia').last);
    expect(find.text('4 Matinada'), findsOneWidget);
    expect(evo.respon('V84=4'), r'!V84=4|Matinada|50|50$');
    await mou(tester, lliscant('Foc'), 100);

    await toca(tester, find.byTooltip('Més opcions de les escenes'));
    await toca(tester, find.text('Treu l’última escena'));
    expect(find.text('Vols treure «Matinada»?'), findsOneWidget);
    await toca(tester, find.text('Treu-la'));
    expect(evo.respon('V84=?'), r'!V84=0|3|8$');
    expect((evo.escenaVista, sessio(tester).escena), (3, 3));

    await toca(tester, find.byTooltip('Afegeix una escena'));
    await toca(tester, find.text('Recupera la que hi havia'));
    expect(find.text('4 Matinada'), findsOneWidget);
    expect(evo.respon('V82=1|1|4'), r'!V82=1|1|4|I:255$');
  });

  testWidgets('afegir en negre: apagada, però amb els colors d’abans', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple();
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Escenes'));
    await toca(tester, find.byTooltip('Afegeix una escena'));
    await toca(tester, find.text('Comença en negre'));
    expect(evo.respon('V82=1|1|4'), r'!V82=1|1|4|I:0$');
    expect(evo.respon('V82=1|4|4'), r'!V82=1|4|4|R:255|G:120|B:0|I:0$');
    expect(
      evo.respon('V82=2|1|4'),
      r'!V82=2|1|4|I:0|R:10|G:20|B:30|W:40|E:0|X:7|X:8$',
    );
    expect(evo.respon('V83=1|4|4'), r'!V83=1|4|4|0|0|100$');
    // Les altres no s'han tocat.
    expect(evo.respon('V82=1|1|3'), r'!V82=1|1|3|I:150$');
  });

  testWidgets('si es talla mentre s’omple, no s’ha afegit cap escena', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple();
    final bluetooth = await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Escenes'));
    evo.enRebre = (t) {
      if (t.startsWith('V82=1|4|4|')) bluetooth.cau();
    };
    await toca(tester, find.byTooltip('Afegeix una escena'));
    await toca(tester, find.text('Copia l’escena anterior'));
    expect(find.text(TextosV3.talladaComprova), findsOneWidget);
    expect(evo.respon('V84=?'), r'!V84=0|3|8$');
    evo.enRebre = null;
    await toca(tester, find.text('Torna a connectar'));
    expect(find.text('Escenes'), findsWidgets);
    expect(sessio(tester).estat.nombreEscenes, 3);
  });

  // Amb V88 és a pessebre_test.dart.
  group('el cicle amb el firmware 3.1', () {
    void engega(EvoSimulat evo, int mode) {
      evo.respon('V11=$mode');
      if (mode == 7) {
        evo
          ..respon('V50=1')
          ..respon('V12=1');
      }
      expect(evo.fase > 0, mode != 2);
    }

    testWidgets('avisa en entrar; si es cancel·la, no s’atura', (tester) async {
      finestra(tester, mobil);
      final evo = exemple(firmware: '3.1.0');
      engega(evo, 7);
      await obreApp(tester, evo, seccio: 'Xarxa');
      await toca(tester, find.text('Escenes'));
      expect(find.text(TextosV3.hiHaCicle), findsOneWidget);
      expect(evo.fase, 1);
      await toca(tester, find.text('Cancel·la'));
      expect(evo.fase, 1);
      expect(find.text('Llums de la cova'), findsOneWidget);
      expect(find.text('Afegeix un dispositiu'), findsOneWidget);
    });

    for (final (mode, nom) in [(7, 'des de l’app'), (1, 'automàtic')]) {
      testWidgets('ofereix tornar-lo a engegar en sortir: $nom', (
        tester,
      ) async {
        finestra(tester, mobil);
        final evo = exemple(firmware: '3.1.0');
        engega(evo, mode);
        await obreApp(tester, evo, seccio: 'Xarxa');
        await toca(tester, find.text('Escenes'));
        await toca(tester, find.text('Continua'));
        expect((evo.fase, evo.mode), (0, 7));
        await toca(tester, find.text('Xarxa'));
        expect(find.text(TextosV3.tornaCicle), findsOneWidget);
        // Tocar a fora és quedar-se.
        await tester.tapAt(const Offset(5, 5));
        await espera(tester);
        expect(find.text('2 Capvespre'), findsOneWidget);
        await toca(tester, find.text('Xarxa'));
        await toca(tester, find.text('Engega’l'));
        expect((evo.fase, evo.mode), (1, mode));
        expect(find.text('Afegeix un dispositiu'), findsOneWidget);
      });
    }

    testWidgets('si es deixa parat, ho torna a dir només en desconnectar', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple(firmware: '3.1.0');
      engega(evo, 1);
      await obreApp(tester, evo, seccio: 'Xarxa');
      await toca(tester, find.text('Escenes'));
      await toca(tester, find.text('Continua'));
      await toca(tester, find.text('Xarxa'));
      await toca(tester, find.text('Deixa-ho parat'));
      await toca(tester, find.text('Escenes'));
      await toca(tester, find.text('Xarxa'));
      expect(find.byType(AlertDialog), findsNothing);
      await toca(tester, find.text('Connectat'));
      await toca(tester, find.text('Desconnecta'));
      expect(find.text(TextosV3.tornaCicle), findsOneWidget);
      await toca(tester, find.text('Engega’l'));
      expect((evo.fase, evo.mode), (1, 1));
      expect(find.byType(PaginaV3), findsNothing);
    });

    testWidgets('el polsador torna a quedar esperant', (tester) async {
      finestra(tester, mobil);
      final evo = exemple(firmware: '3.1.0');
      engega(evo, 2);
      await obreApp(tester, evo, seccio: 'Xarxa');
      await toca(tester, find.text('Escenes'));
      expect(find.text(TextosV3.hiHaPolsador), findsOneWidget);
      await toca(tester, find.text('Continua'));
      expect(evo.mode, 7);
      await tester.binding.handlePopRoute();
      await espera(tester);
      await toca(tester, find.text('Activa’l'));
      expect(evo.mode, 2);
    });

    testWidgets('si el cicle és aturat, no pregunta res', (tester) async {
      finestra(tester, mobil);
      await obreApp(tester, exemple(firmware: '3.1.0'), seccio: 'Xarxa');
      await toca(tester, find.text('Escenes'));
      await toca(tester, find.text('Xarxa'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Afegeix un dispositiu'), findsOneWidget);
    });

    testWidgets('un tall ho recorda, i si l’EVO s’ha reiniciat no pregunta', (
      tester,
    ) async {
      finestra(tester, mobil);
      final evo = exemple(firmware: '3.1.0');
      engega(evo, 1);
      final bluetooth = await obreApp(tester, evo, seccio: 'Xarxa');
      await toca(tester, find.text('Escenes'));
      await toca(tester, find.text('Continua'));
      await toca(tester, find.text('Xarxa'));
      await toca(tester, find.text('Deixa-ho parat'));
      bluetooth.cau();
      await espera(tester);
      expect(find.text(TextosV3.cicleQuedaAturat), findsOneWidget);
      evo.respon('V11=1');
      await toca(tester, find.text('Torna a connectar'));
      await toca(tester, find.text('Connectat'));
      await toca(tester, find.text('Desconnecta'));
      expect(find.byType(PaginaV3), findsNothing);
      expect(evo.fase, 1);
    });
  });

  group('des de la Xarxa', () {
    testWidgets(
      'el cercle obre el mateix control, i enrere torna al dispositiu',
      (tester) async {
        finestra(tester, mobil);
        final evo = exemple()..respon('V85=2');
        evo
          ..respon('V11=1')
          ..rapida.clear();
        await obreApp(tester, evo, seccio: 'Xarxa');
        expect(sessio(tester).escena, 2);
        await toca(tester, find.text('Llums de la cova'));
        final color = tester.widget<CercleLlum>(cercle('Entrada')).color;
        // 255, 80, 0 amb intensitat 120.
        expect(color, const Color(0xFF782600));
        await toca(tester, cercle('Entrada'));
        expect(find.text(TextosV3.hiHaCicle), findsOneWidget);
        await toca(tester, find.text('Continua'));
        expect(find.byType(ControlElement), findsOneWidget);
        expect((evo.escenaVista, evo.fase), (2, 0));
        expect(evo.rapida.last, isTrue);
        await toca(tester, find.text('1 Dia'));
        expect(evo.escenaVista, 1);
        await mou(tester, lliscant('Intensitat'), 100);
        await amunt(tester);
        await toca(tester, find.text('Llums de la cova'));
        expect(find.text(TextosV3.tornaCicle), findsOneWidget);
        await toca(tester, find.text('Engega’l'));
        expect(evo.fase, 1);
        expect(find.text('Sortida 1'), findsOneWidget);
        expect(evo.rapida.last, isFalse);
        expect(
          tester.widget<CercleLlum>(cercle('Entrada')).color,
          const Color(0xFFFF2800),
        );
        // Cancel·lar l'avís deixa al dispositiu.
        await toca(tester, cercle('Entrada'));
        await toca(tester, find.text('Cancel·la'));
        expect(find.text('Sortida 1'), findsOneWidget);
        expect(evo.fase, 1);
      },
    );

    testWidgets(
      'a la tauleta, triar un altre dispositiu també ofereix el cicle',
      (tester) async {
        finestra(tester, tauleta);
        final evo = exemple()..respon('V11=1');
        await obreApp(tester, evo, seccio: 'Xarxa');
        await toca(tester, cercle('Foc'));
        await toca(tester, find.text('Continua'));
        expect(find.byType(ControlElement), findsOneWidget);
        await toca(tester, find.text('Focus gran'));
        await toca(tester, find.text('Engega’l'));
        expect(evo.fase, 1);
        expect(find.byType(ControlElement), findsNothing);
        expect(cercle('Focus'), findsOneWidget);
      },
    );

    testWidgets('d’un llum obert a Escenes, sense preguntes pel mig', (
      tester,
    ) async {
      finestra(tester, tauleta);
      final evo = exemple()..respon('V11=1');
      await obreApp(tester, evo, seccio: 'Xarxa');
      await toca(tester, cercle('Foc'));
      await toca(tester, find.text('Continua'));
      await toca(tester, find.text('Escenes'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ControlElement), findsOneWidget);
      await toca(tester, find.text('Xarxa'));
      expect(find.text(TextosV3.tornaCicle), findsOneWidget);
    });
  });

  testWidgets('una escena que encara no s’ha llegit es llegeix primer', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple(escenes: 8)..retard = const Duration(milliseconds: 60);
    await obreApp(tester, evo);
    evo.rebudes.clear();
    while (find.text('Escenes').evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.tap(find.text('Escenes'));
    await tester.pump(const Duration(milliseconds: 200));
    while (find.text('Escena 8').evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.tap(find.text('Escena 8'));
    await espera(tester);
    await espera(tester);
    await espera(tester);
    final ordre = rebudes(evo, 'V89=').map((t) => t.substring(4, 5)).toList();
    expect(ordre.indexOf('8'), greaterThanOrEqualTo(0));
    expect(ordre.indexOf('8'), lessThan(ordre.indexOf('7')));
  });

  testWidgets('amb una sola escena no hi ha transició ni es pot treure', (
    tester,
  ) async {
    finestra(tester, mobil);
    await obreApp(tester, exemple(escenes: 1), seccio: 'Xarxa');
    await toca(tester, find.text('Escenes'));
    expect(find.byTooltip('Més opcions de les escenes'), findsNothing);
    await toca(tester, cercle('Foc'));
    expect(find.text(TextosV3.unaSolaEscena), findsOneWidget);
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
      await obreApp(tester, exemple(), seccio: 'Xarxa');
      await toca(tester, find.text('Escenes'));
      finestra(tester, mida, lletra: lletra);
      await espera(tester);
      Future<void> passa() async {
        for (var i = 0; i < 9; i++) {
          // Per la vora: al mig hi ha la roda.
          final r = tester.getRect(find.byType(ListView).last);
          await tester.dragFrom(
            Offset(r.left + 6, r.center.dy),
            const Offset(0, -200),
          );
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      final foc = cercle('Focus');
      await tester.scrollUntilVisible(
        foc,
        100,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await toca(tester, foc);
      await passa();
      expect(find.byType(ControlElement), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
