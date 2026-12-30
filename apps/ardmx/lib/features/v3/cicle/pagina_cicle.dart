import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/textos.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import 'botons_cicle.dart';
import 'franges.dart';
import 'quant_dura.dart';
import 'temps_cicle.dart';

class PaginaCicle extends ConsumerWidget {
  const PaginaCicle({super.key, required this.junts, required this.capcalera});

  final bool junts;
  final Widget capcalera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    final cicle = sessio.cicle;
    const marge = EdgeInsets.fromLTRB(MidesV3.marge, 8, MidesV3.marge, 24);
    const titol = Text(TextosV3.cicle, style: EstilsV3.titol);
    if (cicle == null) {
      return ListView(
        padding: marge,
        children: [
          capcalera,
          titol,
          const SizedBox(height: 14),
          const Text(TextosV3.calFirmware, style: EstilsV3.text),
        ],
      );
    }
    Widget seccio(String text, Widget fill) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(text, style: EstilsV3.subtitol.copyWith(fontSize: 18)),
        fill,
      ],
    );
    final unaSola = sessio.estat.nombreEscenes < 2;
    return VigilaCicle(
      child: AmbTemps(
        cicle: cicle,
        durades: sessio.durades,
        builder: (context, posicio) {
          final com = [
            _TargetaCicle(sessio, cicle, posicio),
            if (!unaSola)
              seccio(
                TextosV3.comCanvia,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    FrangesCicle(posicio: posicio),
                    const Text(TextosV3.elsNumeros, style: EstilsV3.petit),
                  ],
                ),
              ),
          ];
          final quant = unaSola
              ? null
              : seccio(TextosV3.quantDura, const QuantDura());
          if (!junts) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: MidesV3.ampladaMaxima,
                ),
                child: ListView(
                  padding: marge,
                  children: [
                    capcalera,
                    titol,
                    const SizedBox(height: 14),
                    for (final x in [...com, ?quant]) ...[
                      x,
                      const SizedBox(height: 22),
                    ],
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: marge,
            children: [
              capcalera,
              titol,
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 28,
                children: [
                  Expanded(
                    flex: 27,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 22,
                      children: com,
                    ),
                  ),
                  Expanded(flex: 20, child: quant ?? const SizedBox()),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TargetaCicle extends StatelessWidget {
  const _TargetaCicle(this.sessio, this.cicle, this.posicio);

  final SessioEvo sessio;
  final EstatCicle cicle;
  final ValueListenable<Posicio> posicio;

  @override
  Widget build(BuildContext context) {
    final durades = sessio.durades;
    final total = durades.isEmpty
        ? cicle.total
        : durades.reduce((a, b) => a + b);
    final unaSola = sessio.estat.nombreEscenes < 2;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ColorsV3.moratFons,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            cicle.configurant > 0
                ? TextosV3.estasConfigurant
                : switch (cicle.marxa) {
                    MarxaCicle.engegat => TextosV3.engegat,
                    MarxaCicle.pausa => TextosV3.enPausa,
                    MarxaCicle.esperaPolsador => TextosV3.esperaPolsador,
                    MarxaCicle.aturat => TextosV3.aturat,
                  },
            style: const TextStyle(fontSize: 14, color: Color(0xFF4A4458)),
          ),
          ValueListenableBuilder(
            valueListenable: posicio,
            builder: (_, p, _) => Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 12,
              children: [
                Text(
                  p.fase == 0 ? TextosV3.aPunt : nomFase(sessio, p.fase),
                  style: EstilsV3.subtitol.copyWith(color: ColorsV3.moratFosc),
                ),
                if (!unaSola)
                  Text(
                    '${rellotge(p.temps)} / ${rellotge(total)}',
                    style: EstilsV3.camp.copyWith(
                      color: ColorsV3.moratFosc,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BotonsCicle(cicle, textEngega: TextosV3.engega),
          if (unaSola || cicle.escenaFixa > 0) ...[
            const SizedBox(height: 10),
            Text(
              unaSola
                  ? TextosV3.cicleUnaEscena
                  : TextosV3.esProva(sessio.etiquetaEscena(cicle.escenaFixa)),
              style: EstilsV3.petit.copyWith(color: ColorsV3.moratFosc),
            ),
          ],
        ],
      ),
    );
  }
}
