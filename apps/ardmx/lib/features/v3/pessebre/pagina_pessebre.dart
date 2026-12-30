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
import '../escenes/tria_escena.dart';

/// L'entrada: què fa el pessebre ara, i què ha de fer sempre. Mirar-ho no
/// canvia res.
class PaginaPessebre extends ConsumerWidget {
  const PaginaPessebre({
    super.key,
    required this.junts,
    required this.capcalera,
  });

  final bool junts;
  final Widget capcalera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    final cicle = sessio.cicle;
    final titol = Text(
      sessio.estat.pessebre.isEmpty
          ? TextosV3.sensePessebre
          : sessio.estat.pessebre,
      style: EstilsV3.titol.copyWith(fontSize: 28),
    );
    final cos = cicle == null
        ? const Text(TextosV3.calFirmware, style: EstilsV3.text)
        : junts
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 28,
            children: [
              Expanded(child: _Ara(sessio, cicle)),
              Expanded(child: _QueHaDeFer(sessio, cicle)),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 22,
            children: [_Ara(sessio, cicle), _QueHaDeFer(sessio, cicle)],
          );
    final llista = ListView(
      padding: const EdgeInsets.fromLTRB(MidesV3.marge, 8, MidesV3.marge, 24),
      children: [capcalera, titol, const SizedBox(height: 18), cos],
    );
    return VigilaCicle(
      child: junts
          ? llista
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: MidesV3.ampladaMaxima,
                ),
                child: llista,
              ),
            ),
    );
  }
}

/// La targeta de dalt.
class _Ara extends ConsumerWidget {
  const _Ara(this.sessio, this.cicle);

  final SessioEvo sessio;
  final EstatCicle cicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configurant = cicle.configurant > 0;
    final color = configurant ? Colors.white : ColorsV3.moratFosc;
    final unaSola = sessio.estat.nombreEscenes < 2;
    final fixa = cicle.desat == QueHaDeFer.escenaFixa;
    final (gran, sota) = switch (cicle.marxa) {
      _ when configurant => (
        TextosV3.aturatA(sessio.etiquetaEscena(cicle.configurant)),
        TextosV3.mentreConfigures,
      ),
      MarxaCicle.engegat => (TextosV3.cicleEnMarxa, null),
      MarxaCicle.pausa => (TextosV3.cicleEnPausa, null),
      _ when fixa || unaSola => (
        TextosV3.escenaTal(
          cicle.escena,
          sessio.estat.escenes[cicle.escena]?.nom ?? '',
        ),
        fixa ? TextosV3.sempreAixi : TextosV3.unicaEscena,
      ),
      final m => (
        m == MarxaCicle.esperaPolsador
            ? TextosV3.esperaPolsador
            : TextosV3.cicleAturat,
        TextosV3.esVeu(sessio.etiquetaEscena(cicle.escena)),
      ),
    };
    final estilSota = EstilsV3.text.copyWith(color: color);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: configurant ? ColorsV3.moratFosc : ColorsV3.moratFons,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            configurant ? TextosV3.estasConfigurant : TextosV3.araMateix,
            style: TextStyle(fontSize: 14, color: color),
          ),
          Text(
            gran,
            style: TextStyle(
              fontSize: 22,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          if (sota != null)
            Text(sota, style: estilSota)
          else
            AmbTemps(
              cicle: cicle,
              durades: sessio.durades,
              builder: (_, posicio) => ValueListenableBuilder(
                valueListenable: posicio,
                builder: (_, p, _) => Text(
                  '${nomFase(sessio, p.fase)} · '
                  '${TextosV3.tempsDe(rellotge(p.temps), rellotge(cicle.total))}',
                  style: estilSota,
                ),
              ),
            ),
          if (configurant) ...[
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => intenta(
                context,
                sessio.estat,
                ref.read(sessioEvoProvider.notifier).fesElDesat,
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 54),
                backgroundColor: Colors.white,
                foregroundColor: ColorsV3.moratFosc,
              ),
              child: Text(
                textTorna(cicle.desat, unaSola: unaSola),
                textAlign: TextAlign.center,
              ),
            ),
          ] else if (!unaSola && (!fixa || cicle.girant)) ...[
            const SizedBox(height: 14),
            BotonsCicle(cicle, textEngega: TextosV3.engegaAra),
            if (fixa) ...[
              const SizedBox(height: 10),
              Text(
                TextosV3.esProva(sessio.etiquetaEscena(cicle.escenaFixa)),
                style: EstilsV3.petit.copyWith(color: color),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// El botó per deixar de configurar i fer el que hi ha desat.
String textTorna(QueHaDeFer desat, {bool unaSola = false}) => switch (desat) {
  QueHaDeFer.escenaFixa => TextosV3.tornaFixa,
  _ when unaSola => TextosV3.acabaConfigurar,
  QueHaDeFer.automatic => TextosV3.tornaEnMarxa,
  QueHaDeFer.polsador => TextosV3.tornaEsperar,
  QueHaDeFer.noTriat => TextosV3.acabaConfigurar,
};

/// Les tres opcions. Triar-ne una la desa i la comença a fer.
class _QueHaDeFer extends ConsumerWidget {
  const _QueHaDeFer(this.sessio, this.cicle);

  final SessioEvo sessio;
  final EstatCicle cicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estat = sessio.estat;
    final control = ref.read(sessioEvoProvider.notifier);
    void tria(QueHaDeFer que, [int escena = 0]) =>
        intenta(context, estat, () => control.triaQueFa(que, escena));
    final unaSola = estat.nombreEscenes < 2;
    final fixa = cicle.desat == QueHaDeFer.escenaFixa;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          TextosV3.queHaDeFer,
          style: EstilsV3.subtitol.copyWith(fontSize: 18),
        ),
        _Opcio(
          nom: TextosV3.unaEscenaFixa,
          detall: TextosV3.unaEscenaFixaDetall,
          triada: fixa,
          // La que es veu, o l'última que s'ha mirat si el cicle va.
          onTria: () => tria(QueHaDeFer.escenaFixa, sessio.escena),
          child: !fixa
              ? null
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var s = 1; s <= estat.nombreEscenes; s++)
                      Pastilla(
                        sessio.etiquetaEscena(s),
                        triada: s == cicle.escenaFixa,
                        onTap: () => tria(QueHaDeFer.escenaFixa, s),
                      ),
                  ],
                ),
        ),
        for (final (que, nom, detall) in [
          (
            QueHaDeFer.automatic,
            TextosV3.cicleAutomatic,
            TextosV3.cicleAutomaticDetall,
          ),
          (
            QueHaDeFer.polsador,
            TextosV3.cicleAmbPolsador,
            TextosV3.cicleAmbPolsadorDetall,
          ),
        ])
          _Opcio(
            nom: nom,
            detall: unaSola ? TextosV3.calMesEscenes : detall,
            triada: cicle.desat == que,
            onTria: unaSola ? null : () => tria(que),
          ),
        Text(
          cicle.desat == QueHaDeFer.noTriat
              ? TextosV3.encaraNoTriat
              : TextosV3.quedaDesat,
          style: EstilsV3.petit.copyWith(height: 1.45),
        ),
      ],
    );
  }
}

class _Opcio extends StatelessWidget {
  const _Opcio({
    required this.nom,
    required this.detall,
    required this.triada,
    required this.onTria,
    this.child,
  });

  final String nom, detall;
  final bool triada;

  /// null si ara no es pot triar.
  final VoidCallback? onTria;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final color = onTria == null ? ColorsV3.voraCamp : ColorsV3.text;
    return Targeta(
      triada: triada,
      onTap: triada ? null : onTria,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          MergeSemantics(
            child: Semantics(
              inMutuallyExclusiveGroup: true,
              checked: triada,
              enabled: onTria != null,
              child: Row(
                spacing: 14,
                children: [
                  Icon(
                    triada
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: onTria == null
                        ? ColorsV3.voraCamp
                        : triada
                        ? ColorsV3.morat
                        : ColorsV3.textFluix,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nom, style: EstilsV3.nom.copyWith(color: color)),
                        Text(
                          detall,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: Color(0xFF4A4458),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}
