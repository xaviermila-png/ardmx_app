import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../dades/cataleg.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import 'control_element.dart';
import 'llum.dart';
import 'peces_escenes.dart';
import 'tria_escena.dart';

/// L'element que té el control obert a Escenes. null: la llista. A la tauleta
/// hi ha sempre un control: si no se n'ha triat cap, el primer.
final elementObertProvider =
    NotifierProvider.autoDispose<ControlElementObert, IdElement?>(
      ControlElementObert.new,
    );

class ControlElementObert extends Notifier<IdElement?> {
  @override
  IdElement? build() => null;

  void obre(IdElement? id) => state = id;
}

class PaginaEscenes extends ConsumerWidget {
  const PaginaEscenes({
    super.key,
    required this.junts,
    required this.capcalera,
  });

  final bool junts;
  final Widget capcalera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estat = ref.watch(sessioEvoProvider).estat;
    final obert = ref.watch(elementObertProvider);
    final control = ref.read(elementObertProvider.notifier);
    // Pot ser que ja no hi sigui.
    final triat = obert == null ? null : estat.element(obert)?.id;
    if (!junts) {
      if (triat != null) {
        return PaginaElement(
          triat,
          key: ValueKey(triat),
          enrere: TextosV3.totsElsLlums,
          onEnrere: () => control.obre(null),
          capcalera: capcalera,
        );
      }
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: MidesV3.ampladaMaxima),
          child: _llista(context, ref, null, capcalera),
        ),
      );
    }
    final visible = triat ?? estat.elements.firstOrNull?.id;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: capcalera,
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _llista(context, ref, visible, null)),
              Expanded(
                child: visible == null
                    ? const SizedBox()
                    : ListView(
                        key: ValueKey(visible),
                        padding: const EdgeInsets.fromLTRB(
                          MidesV3.marge,
                          8,
                          MidesV3.marge,
                          24,
                        ),
                        children: [ControlElement(visible)],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _llista(
    BuildContext context,
    WidgetRef ref,
    IdElement? triat,
    Widget? capcalera,
  ) {
    final sessio = ref.watch(sessioEvoProvider);
    final estat = sessio.estat;
    final ambLlums = estat.dispositius.where((d) => d.elements.isNotEmpty);
    return ListView(
      padding: const EdgeInsets.fromLTRB(MidesV3.marge, 8, MidesV3.marge, 24),
      children: [
        ?capcalera,
        const Text(TextosV3.escenes, style: EstilsV3.titol),
        const SizedBox(height: 10),
        const TriaEscena(),
        if (ambLlums.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(TextosV3.capLlum, style: EstilsV3.textFluix),
          ),
        for (final d in ambLlums) ...[
          const SizedBox(height: 14),
          Text(
            d.nomVisible,
            style: EstilsV3.etiqueta.copyWith(
              fontWeight: FontWeight.w600,
              color: ColorsV3.moratFosc,
            ),
          ),
          const SizedBox(height: 8),
          Targeta(
            marge: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, e) in d.elements.indexed) ...[
                  if (i > 0) const Divider(height: 1, color: ColorsV3.vora),
                  _FilaLlum(e, triada: e.id == triat, key: ValueKey(e.id)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Un llum: el cercle i el nom obren el control, i la intensitat es mou aquí
/// mateix.
class _FilaLlum extends ConsumerWidget {
  const _FilaLlum(this.e, {super.key, required this.triada});

  final ElementEvo e;
  final bool triada;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    final id = (element: e.id, escena: sessio.escena);
    final v = sessio.valors(id);
    final clau = e.clauIntensitat;
    final canals = TextosV3.canalsDe(sessio.estat, e);
    void obre() => ref.read(elementObertProvider.notifier).obre(e.id);
    return ColoredBox(
      color: triada ? ColorsV3.moratFons : Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
        child: Row(
          spacing: 12,
          children: [
            CercleLlum(
              color: v == null ? null : colorQueSurt(e, v.finals(e)),
              nom: e.nomVisible,
              onTap: obre,
            ),
            Expanded(
              child: v == null || clau == null
                  ? InkWell(
                      onTap: obre,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: NomIDetall(e.nomVisible, canals),
                      ),
                    )
                  : Lliscant(
                      nom: e.nomVisible,
                      detall: canals,
                      text: '${percent(v.de(clau))} %',
                      valor: percent(v.de(clau)),
                      estilText: EstilsV3.camp.copyWith(
                        fontWeight: FontWeight.w400,
                        color: ColorsV3.textFluix,
                      ),
                      onNom: obre,
                      onCanvi: (p) => intenta(
                        context,
                        sessio.estat,
                        () => ref.read(sessioEvoProvider.notifier).posaValors(
                          id,
                          {clau: dePercent(p)},
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
