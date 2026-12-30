import 'dart:convert';

import 'package:ardmx/features/ardmx_evo/ardmx_evo_main_menu_screen.dart';
import 'package:ardmx/features/v3/comu/tema.dart';
import 'package:ardmx/features/v3/pagina_v3.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Poppins va dins de l’app, amb els gruixos del disseny', () async {
    final families =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    final poppins = families.singleWhere((f) => f['family'] == TemaV3.lletra);
    final fonts = poppins['fonts'] as List;
    expect([for (final f in fonts) f['weight'] ?? 400], [400, 500, 600]);
    for (final f in fonts) {
      final dades = await rootBundle.load(f['asset'] as String);
      expect(dades.lengthInBytes, greaterThan(100000));
    }
  });

  test('porta la llicència', () async {
    registraLlicenciaPoppins();
    final llicencia = await LicenseRegistry.licenses.firstWhere(
      (l) => l.packages.contains(TemaV3.lletra),
    );
    expect(
      llicencia.paragraphs.map((p) => p.text).join(' '),
      contains('SIL OPEN FONT LICENSE'),
    );
  });

  test('les pantalles d’abans no canvien de lletra', () async {
    // google_fonts faria servir qualsevol fitxer amb aquest nom que fos a la
    // llista de recursos, i canviaria també les pantalles One i EVO v2.
    final recursos = await AssetManifest.loadFromAssetBundle(rootBundle);
    expect(
      recursos.listAssets().where(
        (a) => a.contains('Poppins-') && !a.endsWith('.txt'),
      ),
      isEmpty,
    );
  });

  testWidgets('la pàgina v3 surt amb Poppins i en clar', (tester) async {
    await obreApp(tester, EvoSimulat());
    final context = tester.element(find.text('Tria què fa el pessebre'));
    expect(DefaultTextStyle.of(context).style.fontFamily, TemaV3.lletra);
    final pagina = tester.element(
      find.descendant(
        of: find.byType(PaginaV3),
        matching: find.byType(Scaffold),
      ),
    );
    expect(Theme.of(pagina).brightness, Brightness.light);
    expect(find.byType(ArdmxEvoMainMenuScreen), findsNothing);
  });
}
