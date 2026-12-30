import 'package:ardmx/core/bluetooth/device_identification_service.dart';
import 'package:ardmx/features/ardmx_evo/ardmx_evo_main_menu_screen.dart';
import 'package:ardmx/features/ardmx_one/ardmx_one_screen.dart';
import 'package:ardmx/features/ardmx_one_v2/ardmx_one_v2_main_menu_screen.dart';
import 'package:ardmx/features/splash/splash_screen.dart';
import 'package:ardmx/features/v3/comu/mides.dart';
import 'package:ardmx/features/v3/pagina_v3.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';

String identitat(String tipus, String firmware, {String mes = ''}) =>
    '{"tipus":"$tipus","firmware":"$firmware","num_canals_max":510,'
    '"pin":false$mes}';

void main() {
  test('quines pantalles toquen a cada EVO', () {
    EvoScreens q(int? v, int? m, int? e) =>
        evoScreens(majorVersion: v, minorVersion: m, maxScenes: e);
    expect(q(null, null, null), EvoScreens.v2);
    expect(q(2, 2, null), EvoScreens.v2);
    expect(q(2, 2, 8), EvoScreens.v2);
    expect(q(3, 0, null), EvoScreens.needsFirmwareUpdate);
    expect(q(3, 0, 8), EvoScreens.needsFirmwareUpdate);
    expect(q(3, 1, 8), EvoScreens.needsFirmwareUpdate);
    expect(q(3, 2, 8), EvoScreens.v3);
    expect(q(3, 10, 8), EvoScreens.v3);
    expect(q(4, 0, 8), EvoScreens.v3);
  });

  test('llista i detall junts només amb prou amplada i prou alçada', () {
    expect(llistaIDetallJunts(const Size(411, 869)), isFalse);
    expect(
      llistaIDetallJunts(const Size(869, 411)),
      isFalse,
      reason: 'Note10+ girat',
    );
    expect(llistaIDetallJunts(const Size(1280, 800)), isTrue);
    expect(llistaIDetallJunts(const Size(800, 1280)), isFalse);
  });

  group('en connectar s’obre', () {
    for (final (nom, id, pantalla) in [
      ('l’EVO v2', identitat('ARDMX_EVO', '2.2.0'), ArdmxEvoMainMenuScreen),
      ('l’One v1', identitat('ARDMX_ONE', '1.0.0'), ArdmxOneScreen),
      ('l’One v2', identitat('ARDMX_ONE', '2.0.0'), ArdmxOneV2MainMenuScreen),
      ('l’EVO v3', null, PaginaV3),
    ]) {
      testWidgets(nom, (tester) async {
        // Les pantalles v2 no caben a la finestra de les proves (800 x 600).
        tester.view.physicalSize = const Size(1440, 3040);
        tester.view.devicePixelRatio = 3.5;
        addTearDown(tester.view.reset);
        await obreApp(tester, EvoSimulat(identitat: id));
        expect(find.byType(pantalla), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }
  });

  testWidgets('un firmware 3 antic demana actualitzar i desconnecta', (
    tester,
  ) async {
    await obreApp(
      tester,
      EvoSimulat(
        identitat: identitat('ARDMX_EVO', '3.1.0', mes: ',"escenes_max":8'),
      ),
    );
    expect(find.text("Cal actualitzar l'EVO"), findsOneWidget);
    await tester.tap(find.text("D'acord"));
    await espera(tester);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(PaginaV3), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.ancestor(
              of: find.text('Connectar'),
              matching: find.byWidgetPredicate((w) => w is FilledButton),
            ),
          )
          .enabled,
      isTrue,
    );
  });

  group('PIN', () {
    Future<void> escriu(WidgetTester tester, String pin) async {
      await tester.enterText(find.byType(TextField), pin);
      await tester.tap(find.text('Entrar'));
      await espera(tester);
    }

    testWidgets('en entrar i en tornar a connectar', (tester) async {
      final evo = EvoSimulat(pin: '1234')..pessebre = 'La cova';
      final bluetooth = await obreApp(tester, evo);
      expect(find.text('PIN de connexió'), findsOneWidget);
      expect(find.byType(PaginaV3), findsNothing);
      await escriu(tester, '9999');
      expect(find.text('PIN incorrecte.'), findsOneWidget);
      await escriu(tester, '1234');
      expect(find.text('La cova'), findsOneWidget);

      // En tallar-se, l'EVO oblida que ja s'havia posat el PIN.
      bluetooth.cau();
      await espera(tester);
      expect(find.text('La cova'), findsNothing);
      await tester.tap(find.text('Torna a connectar'));
      await espera(tester);
      expect(find.text('PIN de connexió'), findsOneWidget);
      await escriu(tester, '1234');
      expect(find.text('La cova'), findsOneWidget);
    });

    testWidgets('si es cancel·la en tornar a connectar, continua blocat', (
      tester,
    ) async {
      final evo = EvoSimulat(pin: '1234')..pessebre = 'La cova';
      final bluetooth = await obreApp(tester, evo);
      await escriu(tester, '1234');
      bluetooth.cau();
      await espera(tester);
      await tester.tap(find.text('Torna a connectar'));
      await espera(tester);
      await tester.tap(find.text('Cancel·la'));
      await espera(tester);
      expect(find.text('Cal el PIN per tornar a connectar.'), findsOneWidget);
      expect(find.text('La cova'), findsNothing);
    });
  });
}
