import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ardmx/features/v3/comu/tema.dart';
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
    'V80=3|17|12|descodificador-generic-12|Fons del cel',
    'V81=3|1|Cel de dalt|R:1|G:2|B:3',
    'V81=3|2|Horitzó|R:4|G:5|B:6',
    'V81=3|3|Lluna|R:7|G:8|B:9',
    'V81=3|4|Muntanya|R:10|G:11|B:12',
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

      final bluetooth = await obreApp(tester, _exemple());
      await captura(tester, '${aparell}_1_xarxa');
      await toca(find.text('Afegeix un dispositiu'));
      await captura(tester, '${aparell}_2_quin_aparell');
      await toca(find.text('Descodificador de 12 canals').last);
      await captura(tester, '${aparell}_3_nou_descodificador');
      await tester.enterText(find.widgetWithText(TextField, '29'), '20');
      await espera(tester);
      await captura(tester, '${aparell}_4_adreca_ocupada');
      await enrere();
      await toca(find.text('Focus RGBW'));
      await captura(tester, '${aparell}_5_nou_focus');
      await enrere();
      await enrere();
      await toca(find.text('Llums de la cova').first);
      await captura(tester, '${aparell}_6_descodificador');
      await toca(find.text('3 llums').at(1));
      await captura(tester, '${aparell}_7_separa');
      await toca(find.text('Cancel·la'));
      await toca(find.text('Tira RGB').first);
      await captura(tester, '${aparell}_8_ajunta');
      await toca(find.text('Cancel·la'));
      await tester.drag(find.byType(ListView).last, const Offset(0, 900));
      await espera(tester);
      await toca(find.text('Prova').first);
      await captura(tester, '${aparell}_9_prova');
      await tester.pump(const Duration(seconds: 4));
      await tester.drag(find.byType(ListView).last, const Offset(0, 900));
      await espera(tester);
      await toca(find.text('Canvia'));
      await tester.enterText(find.widgetWithText(TextField, '1'), '29');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await espera(tester);
      await captura(tester, '${aparell}_10_canvia_adreca');
      await toca(find.text('Cancel·la'));
      await tester.drag(find.byType(ListView).last, const Offset(0, 900));
      await espera(tester);
      await toca(find.byTooltip('Més opcions'));
      await toca(find.text('Treu el dispositiu'));
      await captura(tester, '${aparell}_11_treu');
      await toca(find.text('Cancel·la'));
      if (aparell == 'mobil') await enrere();
      await toca(find.text('Focus de la dreta').first);
      await captura(tester, '${aparell}_12_focus');
      bluetooth.cau();
      await espera(tester);
      await captura(tester, '${aparell}_13_connexio_tallada');
      debugDisableShadows = true;
    });
  }
}
