import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../cicle/botons_cicle.dart';
import '../cicle/temps_cicle.dart';
import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';

/// Com el menú principal de l'EVO a l'app de la Store: què fa el pessebre cada
/// dia. Mirar-ho no canvia res.
class MenuPrincipal extends ConsumerWidget {
  const MenuPrincipal({super.key, required this.onConfigura});

  final VoidCallback onConfigura;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    final cicle = sessio.cicle;
    final nom = sessio.estat.pessebre;
    return VigilaCicle(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: MidesV3.ampladaMaxima),
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    MidesV3.marge,
                    12,
                    MidesV3.marge,
                    16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        nom.isEmpty ? TextosV3.sensePessebre : nom,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          color: ColorsV3.textFluix,
                        ),
                      ),
                      Text(
                        queFa(sessio) ?? TextosV3.triaQueFa,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: cicle.desat == QueHaDeFer.noTriat ? 22 : 28,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 104),
                        child: Center(child: _Ara(sessio)),
                      ),
                      const Divider(height: 1, color: Color(0xFFD9D5E3)),
                      const SizedBox(height: 20),
                      _Botons(sessio, onConfigura: onConfigura),
                      const Spacer(),
                      const SizedBox(height: 28),
                      const _So(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «Automàtic», «Manual» o «Escena 3 Nit». null si no s'ha triat res.
String? queFa(SessioEvo sessio) => switch (sessio.cicle.desat) {
  QueHaDeFer.noTriat => null,
  QueHaDeFer.automatic => TextosV3.automatic,
  QueHaDeFer.polsador => TextosV3.manual,
  QueHaDeFer.escenaFixa => TextosV3.escenaTal(
    sessio.cicle.escenaFixa,
    sessio.estat.escenes[sessio.cicle.escenaFixa]?.nom ?? '',
  ),
};

/// La barra del cicle, o què està esperant.
class _Ara extends ConsumerWidget {
  const _Ara(this.sessio);

  final SessioEvo sessio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cicle = sessio.cicle;
    final control = ref.read(sessioEvoProvider.notifier);
    Widget text(String t) => Text(
      t,
      textAlign: TextAlign.center,
      style: EstilsV3.text.copyWith(color: ColorsV3.textFluix),
    );
    Widget ambBoto(String t, String boto, Future<void> Function() ordre) =>
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 10,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 210),
                child: Text(t, style: EstilsV3.text),
              ),
              OutlinedButton(
                onPressed: () => intenta(context, sessio.estat, ordre),
                child: Text(boto),
              ),
            ],
          ),
        );
    if (cicle.marxa == MarxaCicle.engegat) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          BarraCicle(sessio),
          if (cicle.desat == QueHaDeFer.escenaFixa)
            text(TextosV3.provaEnMarxa(queFa(sessio)!)),
        ],
      );
    }
    final fixa = cicle.desat == QueHaDeFer.escenaFixa;
    if (cicle.marxa == MarxaCicle.pausa && !fixa) {
      return ambBoto(TextosV3.estaEnPausa, TextosV3.continua, control.engega);
    }
    if (fixa) {
      return text(
        cicle.girant
            ? TextosV3.provaEnMarxa(queFa(sessio)!)
            : TextosV3.sempreAixi,
      );
    }
    if (cicle.desat == QueHaDeFer.noTriat) return text(TextosV3.encaraNoTriat);
    if (sessio.estat.nombreEscenes < 2) return text(TextosV3.nomesUnaEscena);
    return ambBoto(
      cicle.desat == QueHaDeFer.polsador
          ? TextosV3.esperaAlgu
          : TextosV3.estaAturat,
      TextosV3.engegaAra,
      control.engega,
    );
  }
}

/// Temps, fase i total, i la barra que s'omple.
class BarraCicle extends StatelessWidget {
  const BarraCicle(this.sessio, {super.key});

  final SessioEvo sessio;

  @override
  Widget build(BuildContext context) {
    final durades = sessio.durades;
    final total = durades.isEmpty
        ? sessio.cicle.total
        : durades.reduce((a, b) => a + b);
    const estil = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      color: ColorsV3.morat,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    return AmbTemps(
      cicle: sessio.cicle,
      durades: durades,
      builder: (context, ValueListenable<Posicio> posicio) =>
          ValueListenableBuilder(
            valueListenable: posicio,
            builder: (_, p, _) {
              final fase = p.fase == 0 ? '' : nomFase(sessio, p.fase);
              return Semantics(
                label: TextosV3.cicleVa(
                  rellotge(p.temps),
                  fase,
                  rellotge(total),
                ),
                excludeSemantics: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Text(rellotge(p.temps), style: estil),
                        Expanded(
                          child: Text(
                            fase,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: estil,
                          ),
                        ),
                        Text(rellotge(total), style: estil),
                      ],
                    ),
                    Container(
                      height: 40,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      foregroundDecoration: BoxDecoration(
                        border: Border.all(color: ColorsV3.morat, width: 2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: total == 0
                            ? 0
                            : (p.temps / total).clamp(0, 1),
                        child: const ColoredBox(color: ColorsV3.morat),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }
}

/// Les escenes, i a sota Automàtic, Manual i Configuració. El que surt marcat
/// és el que l'EVO diu que té desat.
class _Botons extends ConsumerWidget {
  const _Botons(this.sessio, {required this.onConfigura});

  final SessioEvo sessio;
  final VoidCallback onConfigura;

  static const _separacio = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estat = sessio.estat;
    final cicle = sessio.cicle;
    void tria(QueHaDeFer que, [int escena = 0]) => intenta(
      context,
      estat,
      () => ref.read(sessioEvoProvider.notifier).triaQueFa(que, escena),
    );
    final unaSola = estat.nombreEscenes < 2;
    // Amb la lletra gran, quatre noms de costat no es podrien llegir.
    final gran = MediaQuery.textScalerOf(context).scale(13) > 17;
    final perFila = gran ? 2 : 4;
    Widget fila(List<Widget> fills, int llocs) => Padding(
      padding: const EdgeInsets.only(bottom: _separacio),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _separacio,
          children: [
            for (var i = 0; i < llocs; i++)
              Expanded(child: i < fills.length ? fills[i] : const SizedBox()),
          ],
        ),
      ),
    );
    final escenes = [
      for (var s = 1; s <= estat.nombreEscenes; s++)
        BotoMenu(
          '$s',
          nom: estat.escenes[s]?.nom ?? '',
          triat: s == cicle.escenaFixa,
          onTap: () => tria(QueHaDeFer.escenaFixa, s),
        ),
    ];
    final modes = [
      for (final (que, nom) in [
        (QueHaDeFer.automatic, TextosV3.automatic),
        (QueHaDeFer.polsador, TextosV3.manual),
      ])
        BotoMenu(
          nom,
          triat: cicle.desat == que,
          onTap: unaSola ? null : () => tria(que),
        ),
      BotoMenu(TextosV3.configuracio, ple: true, onTap: onConfigura),
    ];
    return Column(
      children: [
        for (var i = 0; i < escenes.length; i += perFila)
          fila(escenes.skip(i).take(perFila).toList(), perFila),
        if (gran)
          for (final m in modes) fila([m], 1)
        else
          fila(modes, 3),
      ],
    );
  }
}

class BotoMenu extends StatelessWidget {
  const BotoMenu(
    this.text, {
    super.key,
    this.nom,
    this.triat = false,
    this.ple = false,
    required this.onTap,
  });

  final String text;

  /// Si no és null, [text] és el número d'una escena.
  final String? nom;
  final bool triat, ple;

  /// null si ara no es pot triar.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null
        ? const Color(0xFFA5A1AE)
        : ple
        ? Colors.white
        : triat
        ? ColorsV3.moratFosc
        : const Color(0xFF45424E);
    final gruix = triat
        ? FontWeight.w600
        : ple
        ? FontWeight.w600
        : FontWeight.w500;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: triat,
      label: nom == null ? text : TextosV3.escenaTal(int.parse(text), nom!),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: ple
            ? ColorsV3.morat
            : triat
            ? const Color(0xFFE4DAFA)
            : const Color(0xFFEEECF3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: triat
              ? const BorderSide(color: ColorsV3.morat, width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Una paraula sola no es pot partir: s'encongeix si cal.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      style: TextStyle(
                        fontSize: nom == null ? 14 : 20,
                        fontWeight: gruix,
                        color: color,
                      ),
                    ),
                  ),
                  if (nom case final nom? when nom.isNotEmpty)
                    Text(
                      nom,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.2,
                        fontWeight: gruix,
                        color: color,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La cançó, que es tria a Paràmetres, i el volum.
class _So extends ConsumerWidget {
  const _So();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    const estil = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(TextosV3.canco(sessio.canco), style: estil),
            Text(TextosV3.volum(sessio.volum), style: estil),
          ],
        ),
        Slider(
          value: sessio.volum.clamp(0, maxVolum).toDouble(),
          max: maxVolum.toDouble(),
          semanticFormatterCallback: (v) => TextosV3.volum(v.round()),
          onChanged: (v) {
            if (v.round() == ref.read(sessioEvoProvider).volum) return;
            intenta(
              context,
              sessio.estat,
              () => ref.read(sessioEvoProvider.notifier).posaVolum(v.round()),
            );
          },
        ),
      ],
    );
  }
}
