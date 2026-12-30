import 'dart:convert';

import 'package:ardmx/core/bluetooth/bluetooth_connection_service.dart';
import 'package:ardmx/features/v3/escenes/peces_escenes.dart';
import 'package:ardmx/features/v3/simulador/bluetooth_prova.dart';
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';
import 'package:ardmx/features/v3/simulador/exemple.dart';
import 'package:ardmx/features/v3/simulador/pantalles_prova.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';

const _boto = 'EVO de prova, sense aparell';
const _franja = 'EVO DE PROVA · no hi ha cap aparell';

void main() {
  var ara = 0;

  Future<BluetoothAmbProva> obre(
    WidgetTester tester, {
    bool ambProva = true,
    bool permis = true,
    bool prepara = true,
  }) => obreAmbProva(
    tester,
    rellotge: () => ara,
    ambProva: ambProva,
    permis: permis,
    prepara: prepara,
  );

  Future<void> toca(WidgetTester tester, String text) async {
    final f = find.text(text);
    if (f.evaluate().isEmpty) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
      await espera(tester);
    }
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await espera(tester);
  }

  Color? colorDe(WidgetTester tester, int d, int e) => tester
      .widget<MostraColor>(
        find.descendant(
          of: find.byType(PaginaLlums),
          matching: find.byKey(ValueKey((dispositiu: d, element: e))),
        ),
      )
      .color;

  setUp(() => ara = 0);

  testWidgets('sense l’EVO de prova, el botó no surt', (tester) async {
    await obre(tester, ambProva: false);
    expect(find.text(_boto), findsNothing);
  });

  testWidgets('sense permís de Bluetooth també s’hi pot entrar', (
    tester,
  ) async {
    await obre(tester, permis: false);
    expect(
      find.text('Cal el permís de Bluetooth per continuar.'),
      findsOneWidget,
    );
    await toca(tester, _boto);
    expect(find.text('Menú Principal'), findsOneWidget);
    expect(find.text(_franja), findsOneWidget);
    // Tornar a la pantalla de connexió i entrar-hi un altre cop.
    await tester.binding.handlePopRoute();
    await espera(tester);
    await toca(tester, 'Torna a l’EVO de prova');
    expect(find.text('Menú Principal'), findsOneWidget);
  });

  testWidgets('la franja surt a totes les pantalles', (tester) async {
    await obre(tester);
    await toca(tester, _boto);
    for (final p in ['Escenes', 'Cicle', 'Aparells', 'Eines', 'Paràmetres']) {
      await vesA(tester, p);
      expect(find.text(_franja), findsOneWidget, reason: p);
      expect(find.text('Veure els llums'), findsOneWidget, reason: p);
    }
  });

  testWidgets('els llums són els del DMX, i mirar-los no canvia res', (
    tester,
  ) async {
    final b = await obre(tester);
    await toca(tester, _boto);
    final evo = b.evo!;
    // A mitja transició del primer llum, de Dia (51) a Capvespre (179).
    ara += 30 * 1000000;
    await espera(tester);
    expect((evo.fase, evo.tempsFase), (2, 100));
    await vesA(tester, 'Escenes');
    expect(evo.configurant, isTrue);
    await toca(tester, 'Veure els llums');
    expect(evo.configurant, isTrue);
    final apagat = colorDe(tester, 1, 2);
    evo.respon('V79=2|${evo.escenaVista}|255');
    await espera(tester);
    expect(evo.dmx(2, 2), [255]);
    expect(colorDe(tester, 1, 2), isNot(apagat));
    // Encara que l'app cregui una altra cosa, mana el DMX.
    evo.respon('V79=2|${evo.escenaVista}|0');
    await espera(tester);
    expect(colorDe(tester, 1, 2), const Color(0xFF000000));
    await tester.binding.handlePopRoute();
    await espera(tester);
    expect(find.widgetWithText(AppBar, 'Escenes'), findsOneWidget);
  });

  testWidgets('el polsador només engega en Manual', (tester) async {
    final evo = (await obre(tester)).evo;
    expect(evo, isNull);
    await toca(tester, _boto);
    final b =
        ProviderScope.containerOf(
              tester.element(find.text(_franja)),
            ).read(bluetoothConnectionServiceProvider.notifier)
            as BluetoothAmbProva;
    await toca(tester, 'Veure els llums');
    await toca(tester, 'Prem el polsador');
    expect(find.textContaining('només engega el cicle en Manual'), findsOne);
    await tester.binding.handlePopRoute();
    await espera(tester);
    await toca(tester, 'Manual');
    expect(b.evo!.fase, 0);
    await toca(tester, 'Veure els llums');
    await toca(tester, 'Prem el polsador');
    expect(b.evo!.fase, 1);
    // Una volta sencera, i torna a esperar.
    ara += 200 * 1000000;
    await espera(tester);
    expect((b.evo!.fase, b.evo!.mode), (0, 2));
  });

  testWidgets('el que es canvia es guarda, i es pot tornar a l’exemple', (
    tester,
  ) async {
    var b = await obre(tester);
    await toca(tester, _boto);
    final exemple = jsonEncode(b.evo!.desa());
    b.evo!.respon('V80=1|1|12|descodificador-generic-12|La cova nova');
    b.evo!.respon('V88=final|3|3');
    await espera(tester);
    final canviat = jsonEncode(b.evo!.desa());
    // Es tanca l'app i es torna a obrir.
    await tester.pumpWidget(const SizedBox());
    b = await obre(tester, prepara: false);
    await toca(tester, _boto);
    expect(jsonEncode(b.evo!.desa()), canviat);
    expect(b.evo!.mode, 5);
    await toca(tester, 'Veure els llums');
    expect(find.text('La cova nova'), findsOneWidget);
    await toca(tester, 'Torna a l’exemple');
    await tester.tap(find.widgetWithText(FilledButton, 'Torna a l’exemple'));
    await espera(tester);
    expect(jsonEncode(b.evo!.desa()), exemple);
    await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
    await espera(tester);
    expect(find.text('Llums de la cova'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await espera(tester);
    expect(find.text('Menú Principal'), findsOneWidget);
  });

  testWidgets('treure el corrent talla la connexió i s’hi pot tornar', (
    tester,
  ) async {
    final b = await obre(tester);
    await toca(tester, _boto);
    b.evo!.respon('V88=final|3|3');
    await toca(tester, 'Veure els llums');
    await toca(tester, 'Treu i torna el corrent');
    await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
    await espera(tester);
    // Es continuen veient els llums, amb el que hi havia desat.
    expect(find.text('Llums de la cova'), findsOneWidget);
    expect((b.evo!.mode, b.evo!.connectat), (5, false));
    await tester.binding.handlePopRoute();
    await espera(tester);
    await toca(tester, 'Torna a connectar');
    expect(find.text('Menú Principal'), findsOneWidget);
  });

  testWidgets('després de canviar el nom Bluetooth s’hi pot tornar', (
    tester,
  ) async {
    final b = await obre(tester);
    await toca(tester, _boto);
    // Com el servei de debò, en desconnectar s'oblida de l'aparell.
    await b.disconnect();
    await espera(tester);
    await toca(tester, 'Torna a connectar');
    expect(find.text('Menú Principal'), findsOneWidget);
  });

  test('sense ningú connectat, als 5 minuts deixa de configurar', () {
    final evo = EvoSimulat(rellotge: () => ara);
    posaExemple(evo);
    evo
      ..reinicia()
      ..respon('V85=3')
      ..connectat = false;
    ara += 299 * 1000000;
    evo.volta();
    expect((evo.configurant, evo.fase), (true, 0));
    ara += 1000000;
    evo.volta();
    expect((evo.configurant, evo.fase), (false, 1));
  });
}
