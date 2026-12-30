import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ardmx/features/v3/comu/tema.dart';
import 'package:ardmx/features/v3/escenes/peces_escenes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ajudes.dart';
import 'evo_simulat.dart';

/// Captures de les pantalles amb un EVO simulat. No comproven res: només es fan
/// si es demana.
///
///     flutter test test/v3/captures_test.dart --dart-define=CAPTURES=carpeta
const _carpeta = String.fromEnvironment('CAPTURES');

EvoSimulat _exemple() {
  final evo = EvoSimulat();
  for (final m in [
    'V68=Cova dels pastors',
    'V84=0|3',
    'V84=1|Dia|200|200',
    'V84=2|Capvespre|200|300',
    'V84=3|Nit|200|200',
    'V80=1|1|12|descodificador-generic-12|Llums de la cova',
    'V81=1|1|Foc|I:1',
    'V81=1|2|Torxa|I:2',
    'V81=1|3|Habitació|I:3',
    'V81=1|4|Entrada|R:4|G:5|B:6',
    'V81=1|5|Celler|R:7|G:8|B:9',
    'V81=1|6|Ambient|R:10|G:11|B:12',
    'V80=2|13|4|focus-generic-rgbw-4|Focus de la dreta',
    'V81=2|1|Focus dreta|R:1|G:2|B:3|W:4',
    'V80=3|17|12|descodificador-generic-12|Fons del cel',
    'V81=3|1|Cel de dalt|R:1|G:2|B:3',
    'V81=3|2|Horitzó|R:4|G:5|B:6',
    'V81=3|3|Lluna|R:7|G:8|B:9',
    'V81=3|4|Muntanya|R:10|G:11|B:12',
    for (final (e, color, percent) in [
      ('1|1', '', [20, 70, 40]),
      ('1|2', '', [0, 45, 60]),
      ('1|3', '', [0, 30, 50]),
      ('1|4', 'R:255|G:122|B:20|', [0, 65, 100]),
      ('1|5', 'R:255|G:150|B:40|', [0, 50, 35]),
      ('1|6', 'R:255|G:110|B:50|', [10, 55, 20]),
      ('2|1', 'R:240|G:125|B:40|W:20|', [100, 60, 15]),
      ('3|1', 'R:180|G:70|B:255|', [100, 45, 10]),
      ('3|2', 'R:255|G:70|B:15|', [80, 85, 0]),
      ('3|3', 'R:225|G:235|B:255|', [0, 15, 80]),
      ('3|4', 'R:255|G:100|B:180|', [50, 30, 5]),
    ])
      for (var s = 1; s <= 3; s++)
        'V82=$e|$s|${e == '1|4' && s == 3 ? 'R:0|G:17|B:255|' : color}'
            'I:${(percent[s - 1] * 2.55).round()}',
    'V82=1|4|3|I:38',
    'V83=1|4|2|3|20|80',
    'V85=2',
  ]) {
    evo.respon(m);
  }
  return evo;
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
      if (aparell == 'mobil') {
        await llista(-3000);
        await captura(tester, '${aparell}_28_quant_dura');
        await llista(3000);
      }
      await toca(find.text('20 s').first);
      await captura(tester, '${aparell}_29_escriu_durada');
      await toca(find.text('Cancel·la'));
      await llista(3000);
      evo
        ..respon('V88=1')
        ..fase = 2
        ..tempsFase = 150;
      await menu('10_cicle_en_marxa', []);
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
      debugDisableShadows = true;
    });
  }
}
