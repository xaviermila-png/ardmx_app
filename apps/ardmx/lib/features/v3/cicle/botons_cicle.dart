import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/estils.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';

/// Engega, pausa o continua, i atura.
class BotonsCicle extends ConsumerWidget {
  const BotonsCicle(this.cicle, {super.key, this.petits = false});

  final EstatCicle cicle;

  /// Per a la barra de dalt. Si no hi caben, només les icones.
  final bool petits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final control = ref.read(sessioEvoProvider.notifier);
    final estat = ref.watch(sessioEvoProvider.select((s) => s.estat));
    final (text, icona, ordre) = switch (cicle.marxa) {
      MarxaCicle.engegat => (TextosV3.pausa, Icons.pause, control.pausa),
      MarxaCicle.pausa => (TextosV3.continua, Icons.play_arrow, control.engega),
      _ => (TextosV3.engega, Icons.play_arrow, control.engega),
    };
    final fesMarxa = estat.nombreEscenes < 2
        ? null
        : () => intenta(context, estat, ordre);
    final fesAtura = cicle.girant
        ? () => intenta(context, estat, control.atura)
        : null;
    if (petits &&
        (MediaQuery.sizeOf(context).width < 700 ||
            MediaQuery.textScalerOf(context).scale(10) > 13)) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(tooltip: text, onPressed: fesMarxa, icon: Icon(icona)),
          IconButton(
            tooltip: TextosV3.atura,
            onPressed: fesAtura,
            icon: const Icon(Icons.stop),
          ),
        ],
      );
    }
    final estil = petits ? EstilsV3.botoTargeta : _estil;
    final marxa = FilledButton.icon(
      onPressed: fesMarxa,
      style: estil,
      icon: Icon(icona, size: 22),
      label: Text(text, textAlign: TextAlign.center),
    );
    final atura = OutlinedButton.icon(
      onPressed: fesAtura,
      style: estil,
      icon: const Icon(Icons.stop, size: 22),
      label: const Text(TextosV3.atura, textAlign: TextAlign.center),
    );
    if (petits) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [marxa, atura],
      );
    }
    // De costat no hi caben amb la lletra gran.
    if (MediaQuery.textScalerOf(context).scale(16) > 21) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [marxa, atura],
      );
    }
    return Row(
      spacing: 10,
      children: [
        Expanded(flex: 16, child: marxa),
        Expanded(flex: 11, child: atura),
      ],
    );
  }

  static const _estil = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(64, 54)),
    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
    textStyle: WidgetStatePropertyAll(
      TextStyle(
        fontFamily: 'Poppins',
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// «Dia» o «De Dia a Capvespre».
String nomFase(SessioEvo sessio, int fase) {
  final escena = (fase + 1) ~/ 2;
  final nom = sessio.nomEscena(escena);
  return fase.isOdd
      ? nom
      : TextosV3.deA(
          nom,
          sessio.nomEscena(escena % sessio.estat.nombreEscenes + 1),
        );
}
