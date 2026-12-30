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
import '../dades/xarxa.dart';
import '../escenes/cicle_aturat.dart';
import '../escenes/control_element.dart';
import 'afegir.dart';
import 'barra_canals.dart';
import 'fitxa_dispositiu.dart';
import 'vista.dart';

/// La Xarxa: una pantalla cada vegada, o la llista i el detall [junts].
class PaginaXarxa extends ConsumerWidget {
  const PaginaXarxa({super.key, required this.junts, required this.capcalera});

  final bool junts;

  /// Nom del pessebre i connexió: en un mòbil, només surt a la llista.
  final Widget capcalera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estat = ref.watch(sessioEvoProvider).estat;
    final vista = ref.watch(vistaXarxaProvider);
    // Si el dispositiu ja no hi és (tret, o canviat des d'un altre lloc), es
    // torna a la llista; a la tauleta s'ensenya el primer.
    final triat = switch (vista) {
      VistaDispositiu(:final numero) => estat.dispositiu(numero),
      VistaElement(:final id) => estat.dispositiu(id.dispositiu),
      _ => null,
    };
    final visible = triat ?? (junts ? estat.dispositius.firstOrNull : null);

    final detall = switch (vista) {
      VistaTriaAparell() => const TriaAparell(enrere: TextosV3.xarxa),
      VistaNou(:final model) => NouDispositiu(model, key: ValueKey(model.codi)),
      VistaElement(:final id) when estat.element(id) != null => EntradaEscenes(
        key: const Key('element'),
        cancella: ref.read(vistaXarxaProvider.notifier).enrere,
        child: PaginaElement(
          id,
          enrere: triat!.nomVisible,
          onEnrere: () => _deixa(
            context,
            ref,
            ref.read(vistaXarxaProvider.notifier).enrere,
          ),
        ),
      ),
      _ when visible != null => FitxaDispositiu(
        visible,
        key: ValueKey(visible.numero),
        enrere: junts ? null : TextosV3.xarxa,
      ),
      _ => null,
    };
    if (junts) {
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
                SizedBox(
                  width: 330,
                  child: _llista(context, ref, estat, visible, vista),
                ),
                Expanded(child: detall ?? const SizedBox()),
              ],
            ),
          ),
        ],
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: MidesV3.ampladaMaxima),
        child: detall ?? _llista(context, ref, estat, null, vista, capcalera),
      ),
    );
  }

  /// Fa [despres], però si hi ha el control d'un llum obert primer ofereix de
  /// tornar a engegar el cicle.
  static Future<void> _deixa(
    BuildContext context,
    WidgetRef ref,
    VoidCallback despres,
  ) async {
    if (ref.read(vistaXarxaProvider) is VistaElement &&
        !await surtDEscenes(context, ref)) {
      return;
    }
    if (context.mounted) despres();
  }

  Widget _llista(
    BuildContext context,
    WidgetRef ref,
    EstatEvo estat,
    DispositiuEvo? triat,
    VistaXarxa vista, [
    Widget? capcalera,
  ]) {
    final control = ref.read(vistaXarxaProvider.notifier);
    final ple = estat.primerNumeroLliure == null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(MidesV3.marge, 8, MidesV3.marge, 24),
      children: [
        ?capcalera,
        const Text(TextosV3.xarxa, style: EstilsV3.titol),
        const SizedBox(height: 14),
        BarraCanals(estat),
        const SizedBox(height: 18),
        if (estat.dispositius.isEmpty)
          const Text(TextosV3.capDispositiu, style: EstilsV3.textFluix),
        for (final (i, d) in estat.dispositius.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Fila(
              d,
              color: ColorsV3.dispositiu(i),
              triada:
                  d == triat &&
                  vista is! VistaTriaAparell &&
                  vista is! VistaNou,
              fletxa: !junts,
              onTap: () => _deixa(
                context,
                ref,
                () => control.obre(VistaDispositiu(d.numero)),
              ),
            ),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: ple
              ? null
              : () => _deixa(
                  context,
                  ref,
                  () => control.obre(const VistaTriaAparell()),
                ),
          icon: const Icon(Icons.add),
          label: const Text(TextosV3.afegeixDispositiu),
        ),
        if (ple)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(TextosV3.maximDispositius, style: EstilsV3.petit),
          ),
      ],
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila(
    this.d, {
    required this.color,
    required this.triada,
    required this.fletxa,
    required this.onTap,
  });

  final DispositiuEvo d;
  final Color color;
  final bool triada, fletxa;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: triada,
    child: Targeta(
      triada: triada,
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Container(
              width: 8,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(d.nomVisible, style: EstilsV3.nom),
                  Text(
                    '${d.tipusCurt} · ${TextosV3.canals(d.adreca, d.ultimCanal)}',
                    style: EstilsV3.petit,
                  ),
                  Text(
                    TextosV3.elements(d.elements.length),
                    style: EstilsV3.petit,
                  ),
                ],
              ),
            ),
            if (fletxa)
              const Icon(Icons.chevron_right, color: ColorsV3.textFluix),
          ],
        ),
      ),
    ),
  );
}
