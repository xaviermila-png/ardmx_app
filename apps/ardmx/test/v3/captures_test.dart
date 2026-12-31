import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ardmx/features/v3/comu/colors.dart';
import 'package:ardmx/features/v3/comu/tema.dart';
import 'package:ardmx/features/v3/escenes/peces_escenes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';
import 'package:ardmx/features/v3/simulador/exemple.dart';

/// Captures de les pantalles amb un EVO simulat. No comproven res: només es fan
/// si es demana.
///
///     flutter test test/v3/captures_test.dart --dart-define=CAPTURES=carpeta
const _carpeta = String.fromEnvironment('CAPTURES');

/// L'exemple de l'EVO de prova, però sense triar què fa.
EvoSimulat _exemple() {
  final evo = EvoSimulat();
  posaExemple(evo);
  return evo
    ..desat = 7
    ..reinicia()
    ..respon('V85=2');
}

Future<void> _lletres() async {
  final poppins = FontLoader(TemaV3.lletra);
  for (final gruix in [400, 500, 600]) {
    poppins.addFont(rootBundle.load('assets/fonts/poppins_$gruix.ttf'));
  }
  await poppins.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

/// google_fonts mira de baixar la lletra de les pantalles d'abans: que s'esperi.
class _SenseInternet extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Mai();
}

class _Mai implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation crida) =>
      crida.isMethod ? Completer<HttpClientRequest>().future : null;
}

void main() {
  Future<void> captura(WidgetTester tester, String nom) async {
    final capa = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    final mida = tester.view.physicalSize / tester.view.devicePixelRatio;
    await tester.runAsync(() async {
      final imatge = await capa.toImage(
        Offset.zero & (mida * tester.view.devicePixelRatio),
      );
      final dades = await imatge.toByteData(format: ui.ImageByteFormat.png);
      File('$_carpeta/$nom.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(dades!.buffer.asUint8List());
    });
  }

  for (final (aparell, mida) in [
    ('mobil', const Size(411, 869)),
    ('tauleta', const Size(1180, 820)),
  ]) {
    testWidgets('captures: $aparell', skip: _carpeta.isEmpty, (tester) async {
      debugDisableShadows = false;
      HttpOverrides.global = _SenseInternet();
      await _lletres();
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = mida * 2;
      addTearDown(tester.view.reset);
      Future<void> toca(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pump();
        await tester.tap(f);
        await espera(tester);
      }

      Future<void> enrere() async {
        await tester.binding.handlePopRoute();
        await espera(tester);
      }

      /// Mou totes les llistes, per la vora: al mig hi ha la roda i els
      /// controls.
      Future<void> llista(double dy) async {
        for (final l in find.byType(ListView).evaluate().toList()) {
          final r = tester.getRect(find.byWidget(l.widget));
          await tester.dragFrom(Offset(r.left + 6, r.center.dy), Offset(0, dy));
          await espera(tester);
        }
      }

      final evo = _exemple()..respon('V88=desat');
      final bluetooth = await obreApp(tester, evo);
      Future<void> menu(String nom, List<String> ordres) async {
        ordres.forEach(evo.respon);
        await espera(tester);
        await espera(tester);
        await captura(tester, '${aparell}_$nom');
      }

      await menu('1_menu_sense_triar', []);
      evo
        ..respon('V88=final|1')
        ..respon('V88=1')
        ..fase = 4
        ..tempsFase = 20;
      await menu('2_menu_automatic', []);
      await menu('3_menu_manual', ['V88=0', 'V88=final|2']);
      await menu('4_menu_escena', ['V88=final|3|3']);
      await toca(find.text('Configuració'));
      await captura(tester, '${aparell}_5_configuracio');
      await toca(find.text('Eines'));
      await captura(tester, '${aparell}_6_eines');
      await enrere();
      await toca(find.text('Paràmetres'));
      await captura(tester, '${aparell}_7_parametres');
      if (aparell == 'mobil') {
        for (var i = 0; i < 3; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -900));
          await espera(tester);
        }
        await captura(tester, '${aparell}_8_parametres_final');
      }
      await enrere();
      await toca(find.text('Cicle'));
      await captura(tester, '${aparell}_9_cicle_aturat');
      await toca(find.byKey(const ValueKey('part 1')));
      await captura(tester, '${aparell}_28_quant_dura');
      await toca(find.byKey(const Key('escriuDurada')));
      await captura(tester, '${aparell}_29_escriu_durada');
      await toca(find.text('Cancel·la'));
      await enrere();
      await llista(3000);
      evo
        ..respon('V88=1')
        ..fase = 2
        ..tempsFase = 150;
      await menu('10_cicle_en_marxa', []);
      if (aparell == 'mobil') {
        await tester.dragFrom(const Offset(8, 600), const Offset(0, -330));
        await espera(tester);
        await captura(tester, '${aparell}_33_grafic');
        tester.view.physicalSize = const Size(869, 411) * 2;
        await espera(tester);
        await captura(tester, '${aparell}_34_grafic_girat');
        await toca(find.byKey(const ValueKey('part 2')));
        await captura(tester, '${aparell}_35_quant_dura_girat');
        await enrere();
        tester.view.physicalSize = mida * 2;
        await espera(tester);
      }
      await enrere();
      await toca(find.text('Escenes'));
      await toca(find.text('2 Capvespre'));
      await llista(3000);
      await captura(tester, '${aparell}_11_escenes');
      Finder cercle(String nom) =>
          find.byWidgetPredicate((w) => w is CercleLlum && w.nom == nom);
      await toca(cercle('Entrada'));
      await llista(3000);
      await captura(tester, '${aparell}_12_control');
      if (aparell == 'mobil') {
        await llista(-3000);
        await captura(tester, '${aparell}_27_transicio');
      }
      if (aparell == 'mobil') await enrere();
      await llista(3000);
      await toca(find.byTooltip('Afegeix una escena'));
      await captura(tester, '${aparell}_13_afegeix_escena');
      await toca(find.text('Cancel·la'));
      await enrere();
      await toca(find.text('Aparells'));
      await captura(tester, '${aparell}_14_aparells');
      await toca(find.text('Afegeix un aparell'));
      await captura(tester, '${aparell}_15_quin_aparell');
      await toca(find.text('Descodificador de 12 canals').last);
      await captura(tester, '${aparell}_16_nou_descodificador');
      await tester.enterText(find.widgetWithText(TextField, '29'), '20');
      await espera(tester);
      await captura(tester, '${aparell}_17_adreca_ocupada');
      await enrere();
      await toca(find.text('Focus RGBW'));
      await captura(tester, '${aparell}_18_nou_focus');
      await enrere();
      await enrere();
      await toca(find.text('Llums de la cova').first);
      await captura(tester, '${aparell}_19_descodificador');
      await toca(find.text('3 llums').at(1));
      await captura(tester, '${aparell}_20_separa');
      await toca(find.text('Cancel·la'));
      await toca(find.text('Tira RGB').first);
      await captura(tester, '${aparell}_21_ajunta');
      await toca(find.text('Cancel·la'));
      await tester.drag(find.byType(ListView).last, const Offset(0, 900));
      await espera(tester);
      await toca(find.text('Prova').first);
      await captura(tester, '${aparell}_22_prova');
      await tester.pump(const Duration(seconds: 4));
      await tester.drag(find.byType(ListView).last, const Offset(0, 900));
      await espera(tester);
      await toca(find.text('Canvia'));
      await tester.enterText(find.widgetWithText(TextField, '1'), '29');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await espera(tester);
      await captura(tester, '${aparell}_23_canvia_adreca');
      await toca(find.text('Cancel·la'));
      await tester.drag(find.byType(ListView).last, const Offset(0, 900));
      await espera(tester);
      await toca(find.byTooltip('Més opcions'));
      await toca(find.text('Treu l’aparell'));
      await captura(tester, '${aparell}_24_treu');
      await toca(find.text('Cancel·la'));
      if (aparell == 'mobil') await enrere();
      await toca(find.text('Focus de la dreta').first);
      await captura(tester, '${aparell}_25_focus');

      bluetooth.cau();
      await espera(tester);
      await captura(tester, '${aparell}_26_connexio_tallada');

      // L'EVO de prova, sense aparell.
      var ara = 0;
      await tester.pumpWidget(const SizedBox());
      await obreAmbProva(
        tester,
        rellotge: () => ara,
        tema: ThemeData(
          colorSchemeSeed: ColorsV3.morat,
          fontFamily: TemaV3.lletra,
        ),
      );
      await captura(tester, '${aparell}_30_connexio_evo_de_prova');
      await toca(find.text('EVO de prova, sense aparell'));
      ara += 31 * 1000000;
      await espera(tester);
      await espera(tester);
      await captura(tester, '${aparell}_31_menu_evo_de_prova');
      await toca(find.text('Veure els llums'));
      await captura(tester, '${aparell}_32_veure_els_llums');
      debugDisableShadows = true;
    });
  }
}
