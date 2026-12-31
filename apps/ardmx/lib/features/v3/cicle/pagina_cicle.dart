import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/textos.dart';
import '../comunicacio/errors.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import 'botons_cicle.dart';
import 'grafic_cicle.dart';
import 'quant_dura.dart';
import 'temps_cicle.dart';

/// Provar el cicle i posar quant dura. Quan la prova s'acaba, l'EVO torna a
/// configurar: vegeu [ControlSessio.tornaAConfigurar].
class PaginaCicle extends ConsumerStatefulWidget {
  const PaginaCicle({super.key, required this.junts, required this.onGira});

  final bool junts;

  /// Posa la pantalla de costat.
  final VoidCallback onGira;

  /// Amb el mòbil de costat, només el gràfic: els botons són a la barra de dalt.
  static bool nomesGrafic(SessioEvo sessio, Size finestra) =>
      sessio.estat.nombreEscenes >= 2 &&
      GraficCicle.esPot(sessio) &&
      mobilGirat(finestra);

  @override
  ConsumerState<PaginaCicle> createState() => _PaginaCicleState();
}

class _PaginaCicleState extends ConsumerState<PaginaCicle> {
  /// On s'ha posat la ratlla del gràfic amb el dit.
  final _tocat = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _tocat.dispose();
    super.dispose();
  }

  static Future<void> _reprenConfigurar(ControlSessio control) async {
    try {
      await control.tornaAConfigurar();
    } on ErrorComunicacio {
      // Es torna a provar a la propera resposta de l'EVO.
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessio = ref.watch(sessioEvoProvider);
    final cicle = sessio.cicle;
    final finestra = MediaQuery.sizeOf(context);
    const marge = EdgeInsets.fromLTRB(MidesV3.marge, 8, MidesV3.marge, 24);
    ref.listen(sessioEvoProvider.select((s) => s.cicle), (_, c) {
      if (c.girant) _tocat.value = null;
      if (!c.girant &&
          c.configurant == 0 &&
          ref.read(sessioEvoProvider).potCanviar) {
        _reprenConfigurar(ref.read(sessioEvoProvider.notifier));
      }
    });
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
          if (PaginaCicle.nomesGrafic(sessio, finestra)) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                MidesV3.marge,
                2,
                MidesV3.marge,
                4,
              ),
              child: GraficCicle(
                posicio: posicio,
                tocat: _tocat,
                pantallaSencera: true,
              ),
            );
          }
          final com = [
            _TargetaCicle(sessio, cicle, posicio),
            if (!unaSola)
              GraficCicle(
                posicio: posicio,
                tocat: _tocat,
                onGira: mobilDret(finestra) ? widget.onGira : null,
              ),
          ];
          final quant = unaSola
              ? null
              : seccio(TextosV3.quantDura, const QuantDura());
          if (!widget.junts) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: MidesV3.ampladaMaxima,
                ),
                child: ListView(
                  padding: marge,
                  children: [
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
          Text(switch (cicle.marxa) {
            MarxaCicle.engegat => TextosV3.engegat,
            MarxaCicle.pausa => TextosV3.enPausa,
            _ => TextosV3.aturat,
          }, style: const TextStyle(fontSize: 14, color: Color(0xFF4A4458))),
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
          BotonsCicle(cicle),
          const SizedBox(height: 10),
          Text(
            unaSola
                ? TextosV3.cicleUnaEscena
                : cicle.desat == QueHaDeFer.noTriat
                ? TextosV3.esProvaNoTriat
                : TextosV3.esProva,
            style: EstilsV3.petit.copyWith(color: ColorsV3.moratFosc),
          ),
        ],
      ),
    );
  }
}
