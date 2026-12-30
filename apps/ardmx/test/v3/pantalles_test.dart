import 'package:ardmx/features/splash/splash_screen.dart';
import 'package:ardmx/features/v3/dades/model.dart';
import 'package:ardmx/features/v3/dades/sessio.dart';
import 'package:ardmx/features/v3/pagina_v3.dart';
import 'package:ardmx/features/v3/xarxa/interruptors_dip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'evo_simulat.dart';

EvoSimulat exemple() {
  final evo = EvoSimulat();
  for (final m in [
    'V68=Cova dels pastors',
    'V84=0|2',
    'V80=1|1|12|descodificador-generic-12|Llums de la cova',
    'V81=1|1|Foc|I:1',
    'V81=1|2|Torxa|I:2',
    'V81=1|3|Habitació|I:3',
    'V81=1|4|Entrada|R:4|G:5|B:6',
    'V81=1|5|Celler|R:7|G:8|B:9',
    'V81=1|6|Ambient|R:10|G:11|B:12',
    'V80=2|13|4|focus-generic-rgbw-4|Focus de la dreta',
    'V81=2|1|Focus dreta|R:1|G:2|B:3|W:4',
  ]) {
    expect(evo.respon(m), isNot(contains('ERROR')), reason: m);
  }
  return evo;
}

void main() {
  void finestra(WidgetTester tester, Size mida, {double lletra = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = mida;
    tester.platformDispatcher.textScaleFactorTestValue = lletra;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  const mobil = Size(411, 869), tauleta = Size(1180, 820);

  Future<void> toca(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await espera(tester);
  }

  EstatEvo estat(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(PaginaV3)),
  ).read(sessioEvoProvider).estat;

  Finder boto(String text) => find.ancestor(
    of: find.text(text),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );

  testWidgets('mòbil: la llista i, en tocar-ne un, el dispositiu', (
    tester,
  ) async {
    finestra(tester, mobil);
    await obreApp(tester, exemple(), seccio: 'Xarxa');
    expect(find.text('Cova dels pastors'), findsOneWidget);
    expect(find.text('16 de 510'), findsOneWidget);
    expect(find.text('6 elements'), findsOneWidget);
    expect(find.text('Focus RGBW · canals 13 a 16'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    await toca(tester, find.text('Llums de la cova'));
    expect(find.text('Sortida 1'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    // El botó enrere del mòbil torna a la llista, no desconnecta.
    await tester.binding.handlePopRoute();
    await espera(tester);
    expect(find.text('16 de 510'), findsOneWidget);
    // Després, al Pessebre, que és l'entrada.
    await tester.binding.handlePopRoute();
    await espera(tester);
    expect(find.text('Què ha de fer'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await espera(tester);
    expect(find.text('Vols desconnectar-te de l’EVO?'), findsOneWidget);
    await toca(tester, find.text('Desconnecta'));
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('tauleta: llista i detall junts; mòbil girat, no', (
    tester,
  ) async {
    finestra(tester, tauleta);
    await obreApp(tester, exemple(), seccio: 'Xarxa');
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('16 de 510'), findsOneWidget);
    expect(find.text('Sortida 1'), findsOneWidget);
    await toca(tester, find.text('Focus de la dreta'));
    expect(find.text('Llum del focus'), findsOneWidget);
    tester.view.physicalSize = const Size(869, 411);
    await espera(tester);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Llum del focus'), findsOneWidget);
    expect(find.text('16 de 510'), findsNothing);
  });

  testWidgets('afegir un descodificador', (tester) async {
    finestra(tester, mobil);
    final evo = exemple();
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Afegeix un dispositiu'));
    for (final t in ['Relé', 'ARDMX Media', 'Descriu un altre aparell']) {
      expect(find.text(t), findsNothing);
    }
    await toca(tester, find.text('Descodificador de 12 canals'));
    expect(find.text('Descodificador 1'), findsOneWidget);
    expect(find.text('Lliure. Ocuparà els canals 17 a 28.'), findsOneWidget);

    // Una adreça ocupada: diu de qui és i no deixa continuar.
    await tester.enterText(find.widgetWithText(TextField, '17'), '10');
    await espera(tester);
    expect(
      find.text('Trepitja «Llums de la cova», que ocupa els canals 1 a 12.'),
      findsOneWidget,
    );
    expect(
      tester.widget<ButtonStyleButton>(boto('Afegeix-lo')).enabled,
      isFalse,
    );
    await tester.enterText(find.widgetWithText(TextField, '10'), '500');
    await espera(tester);
    expect(find.text('Ha de ser un número de l’1 al 499.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '500'), '29');
    await espera(tester);
    await toca(tester, find.byTooltip('Una adreça menys'));
    await tester.enterText(
      find.byKey(const Key('nom')),
      'Església de Sant Llorenç del Munt',
    );
    await toca(tester, boto('Afegeix-lo'));
    expect(estat(tester).dispositiu(3)!.nom, 'Església de Sant Lloren');
    expect(estat(tester).dispositiu(3)!.adreca, 28);
    expect(find.text('Sortida 4'), findsOneWidget);
    expect(evo.respon('V81=3'), r'!V81=3|1,2,3,4$');
  });

  testWidgets('el focus RGBW: en canviar de mode canvia l’adreça proposada', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple()..respon('V80=3|21|12|x|Y');
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Afegeix un dispositiu'));
    await toca(tester, find.text('Focus RGBW'));
    expect(find.text('Lliure. Ocuparà els canals 17 a 20.'), findsOneWidget);
    await toca(tester, find.text('8 canals'));
    expect(find.text('Lliure. Ocuparà els canals 33 a 40.'), findsOneWidget);
    await toca(tester, boto('Afegeix-lo'));
    expect(estat(tester).dispositiu(4)!.elements.single.atributs.length, 8);
    expect(find.textContaining('Encara no fa llum'), findsOneWidget);
  });

  testWidgets('separar demana els noms abans; cancel·lar no envia res', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple();
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Llums de la cova'));
    evo.rebudes.clear();
    await toca(tester, find.text('3 llums').at(1));
    expect(find.text('Es perdrà el nom «Entrada».'), findsOneWidget);
    await toca(tester, find.text('Cancel·la'));
    expect(evo.rebudes, isEmpty);
    await toca(tester, find.text('3 llums').at(1));
    await tester.enterText(find.widgetWithText(TextField, 'Llum 5'), 'Far');
    await toca(tester, boto('Separa'));
    expect(evo.rebudes.take(3), [
      'V81=1|4|Llum 4|I:4',
      'V81=1|7|Far|I:5',
      'V81=1|8|Llum 6|I:6',
    ]);
    expect(find.widgetWithText(TextField, 'Far'), findsOneWidget);

    await toca(tester, find.text('Tira RGB').first);
    expect(
      find.text('Es perdran els noms «Foc», «Torxa» i «Habitació».'),
      findsOneWidget,
    );
    await toca(tester, boto('Ajunta'));
    expect(evo.respon('V81=1|1'), r'!V81=1|1|Tira 1|R:1|G:2|B:3$');
  });

  testWidgets('un nom es desa en acabar, i buit torna el d’abans', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple();
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Llums de la cova'));
    evo.rebudes.clear();
    await tester.enterText(find.widgetWithText(TextField, 'Foc'), 'Foguera');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await espera(tester);
    expect(evo.rebudes, ['V81=1|1|Foguera|I:1']);
    await tester.enterText(find.widgetWithText(TextField, 'Foguera'), ' ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await espera(tester);
    expect(find.widgetWithText(TextField, 'Foguera'), findsOneWidget);
    expect(evo.rebudes, hasLength(1));
    // Sortir sense tancar el teclat també el desa.
    await tester.enterText(find.widgetWithText(TextField, 'Torxa'), 'Fanal');
    await tester.binding.handlePopRoute();
    await espera(tester);
    expect(evo.respon('V81=1|2'), r'!V81=1|2|Fanal|I:2$');
  });

  testWidgets('Prova: només un alhora, i s’acaba sola', (tester) async {
    finestra(tester, mobil);
    final evo = exemple();
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Llums de la cova'));
    await toca(tester, find.text('Prova').at(0));
    expect(evo.provant, (1, 1));
    expect(find.text('Provant…'), findsOneWidget);
    await toca(tester, find.text('Prova').at(0));
    expect(evo.provant, (1, 2));
    expect(find.text('Provant…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Provant…'), findsNothing);
  });

  testWidgets('Prova no surt amb el firmware 3.0 ni en aparells desconeguts', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple()
      ..respon('V80=3|40|1|rele|Motor')
      ..respon('V81=3|1|Molí|I:1');
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Motor'));
    expect(find.widgetWithText(TextField, 'Molí'), findsOneWidget);
    expect(find.text('Prova'), findsNothing);
    await tester.binding.handlePopRoute();
    await espera(tester);
    evo.firmware = '3.0.0';
    await toca(tester, find.text('Connectat'));
    await toca(tester, find.text('Torna a llegir l’EVO'));
    await toca(tester, find.text('Llums de la cova'));
    expect(find.text('Sortida 1'), findsOneWidget);
    expect(find.text('Prova'), findsNothing);
  });

  testWidgets('canviar l’adreça, el nom, i treure’l amb confirmació', (
    tester,
  ) async {
    finestra(tester, mobil);
    final evo = exemple();
    await obreApp(tester, evo, seccio: 'Xarxa');
    await toca(tester, find.text('Focus de la dreta'));
    await toca(tester, boto('Canvia'));
    await tester.enterText(find.widgetWithText(TextField, '13'), '12');
    await espera(tester);
    expect(find.textContaining('Trepitja «Llums de la cova»'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '12'), '15');
    await espera(tester);
    await toca(tester, boto('Canvia').last);
    expect(
      evo.respon('V80=2'),
      r'!V80=2|15|4|focus-generic-rgbw-4|Focus de la dreta$',
    );
    await toca(tester, find.byTooltip('Canvia el nom'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Focus de la dreta'),
      'Lluna',
    );
    await toca(tester, boto('Canvia').last);
    expect(estat(tester).dispositiu(2)!.nom, 'Lluna');
    await toca(tester, find.byTooltip('Més opcions'));
    await toca(tester, find.text('Treu el dispositiu'));
    expect(find.text('Vols treure «Lluna»?'), findsOneWidget);
    await toca(tester, boto('Treu-lo'));
    expect(estat(tester).dispositius, hasLength(1));
    expect(find.text('12 de 510'), findsOneWidget);
  });

  test('interruptors DIP: sumen l’adreça', () {
    expect(dipsAOn(1), [1]);
    expect(dipsAOn(13), [1, 3, 4]);
    expect(dipsAOn(25), [1, 4, 5]);
    expect(dipsAOn(256), [9]);
    for (var a = 1; a <= 510; a++) {
      expect(dipsAOn(a).fold(0, (s, n) => s + (1 << (n - 1))), a);
    }
  });

  testWidgets('els interruptors es dibuixen només als descodificadors', (
    tester,
  ) async {
    finestra(tester, mobil);
    await obreApp(tester, exemple(), seccio: 'Xarxa');
    void posicio(List<int> on) {
      for (var n = 1; n <= 9; n++) {
        final clau = Key('dip$n-${on.contains(n) ? 'on' : 'off'}');
        expect(find.byKey(clau), findsOneWidget, reason: '$clau');
      }
    }

    await toca(tester, find.text('Llums de la cova'));
    await toca(tester, boto('Canvia'));
    posicio([1]);
    expect(find.text('És l’adreça d’ara.'), findsOneWidget);
    expect(find.textContaining('Lliure'), findsNothing);
    expect(find.text('A ON: només l’1. La resta, a OFF.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '1'), '25');
    await espera(tester);
    posicio([1, 4, 5]);
    expect(find.text('A ON: 1, 4 i 5. La resta, a OFF.'), findsOneWidget);
    // Una adreça ocupada: cap dibuix que convidi a posar-la.
    await tester.enterText(find.widgetWithText(TextField, '25'), '10');
    await espera(tester);
    expect(find.byType(InterruptorsDip), findsNothing);
    await toca(tester, find.text('Cancel·la'));
    await tester.binding.handlePopRoute();
    await espera(tester);
    await toca(tester, find.text('Focus de la dreta'));
    await toca(tester, boto('Canvia'));
    expect(find.byType(InterruptorsDip), findsNothing);
  });

  testWidgets('un tall tanca el diàleg obert i ho bloqueja tot', (
    tester,
  ) async {
    finestra(tester, mobil);
    final bluetooth = await obreApp(tester, exemple(), seccio: 'Xarxa');
    await toca(tester, find.text('Llums de la cova'));
    await toca(tester, find.text('3 llums').at(1));
    bluetooth.cau();
    await espera(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Sortida 1'), findsNothing);
    await toca(tester, find.text('Torna a connectar'));
    expect(find.text('Sortida 1'), findsOneWidget);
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
      // La pantalla d'inici, que no és de la v3, no cap en les més petites.
      finestra(tester, mobil);
      await obreApp(tester, exemple(), seccio: 'Xarxa');
      finestra(tester, mida, lletra: lletra);
      await espera(tester);
      final vista = find.byType(Scrollable);
      Future<void> passa() async {
        for (var i = 0; i < 6; i++) {
          await tester.drag(vista.last, const Offset(0, -300));
          await espera(tester);
        }
      }

      final nom = find.text('Llums de la cova');
      await toca(tester, nom.first);
      await toca(tester, find.text('Canvia').first);
      expect(find.byType(InterruptorsDip), findsOneWidget);
      await toca(tester, find.text('Cancel·la'));
      await passa();
      // Torna a la llista i mira afegir.
      if (find.byType(NavigationRail).evaluate().isEmpty) {
        await tester.binding.handlePopRoute();
        await espera(tester);
      }
      await tester.scrollUntilVisible(
        find.text('Afegeix un dispositiu'),
        200,
        scrollable: vista.first,
      );
      await toca(tester, find.text('Afegeix un dispositiu'));
      await tester.scrollUntilVisible(
        find.text('Focus RGBW'),
        200,
        scrollable: vista.last,
      );
      await toca(tester, find.text('Focus RGBW').last);
      await passa();
      expect(tester.takeException(), isNull);
    });
  }
}
