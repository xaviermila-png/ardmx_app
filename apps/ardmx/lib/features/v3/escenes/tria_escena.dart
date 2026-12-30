import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../comunicacio/errors.dart';
import '../dades/feines_escenes.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';

/// Les escenes, per triar quina es configura. La triada és la que es veu al
/// pessebre.
class TriaEscena extends ConsumerWidget {
  const TriaEscena({super.key});

  Future<void> _canviaNom(BuildContext context, WidgetRef ref) async {
    final sessio = ref.read(sessioEvoProvider);
    final control = ref.read(sessioEvoProvider.notifier);
    final e = sessio.estat.escenes[sessio.escena];
    if (e == null) return;
    final noms = await demanaNoms(
      context,
      titol: TextosV3.canviaNomEscena,
      explicacio: TextosV3.exempleEscena,
      accio: TextosV3.canvia,
      noms: [(etiqueta: TextosV3.comSeNDiu, proposta: e.nomVisible)],
      maxBytes: maxBytesNomEscena,
    );
    if (noms == null || noms.single == e.nomVisible || !context.mounted) {
      return;
    }
    await intenta(
      context,
      sessio.estat,
      () => control.posaNomEscena(e.numero, noms.single),
    );
  }

  Future<void> _afegeix(BuildContext context, WidgetRef ref) async {
    final estat = ref.read(sessioEvoProvider).estat;
    final control = ref.read(sessioEvoProvider.notifier);
    final feines = ref.read(feinesEscenesProvider);
    final ultima = estat.nombreEscenes;
    var hiHaRes = false;
    try {
      hiHaRes = await control.teContingut(ultima + 1);
    } on ErrorComunicacio catch (e) {
      if (context.mounted && e is! ConnexioTallada) {
        avisa(context, e.missatge(estat));
      }
      return;
    }
    if (!context.mounted) return;
    final com = await showDialog<ComencaEscena>(
      context: context,
      builder: (context) {
        void tria(ComencaEscena c) => Navigator.pop(context, c);
        return AlertDialog(
          title: const Text(TextosV3.afegeixEscena),
          scrollable: true,
          constraints: MidesV3.dialeg,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              const Text(TextosV3.comComenca),
              FilledButton(
                onPressed: () => tria(ComencaEscena.copia),
                child: const Text(TextosV3.copiaEscena),
              ),
              OutlinedButton(
                onPressed: () => tria(ComencaEscena.negre),
                child: const Text(TextosV3.comencaNegre),
              ),
              if (hiHaRes) ...[
                OutlinedButton(
                  onPressed: () => tria(ComencaEscena.recupera),
                  child: const Text(TextosV3.recuperaEscena),
                ),
                const Text(TextosV3.recuperaDetall, style: EstilsV3.petit),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(TextosV3.cancella),
            ),
          ],
        );
      },
    );
    if (com == null || !context.mounted) return;
    await intenta(context, estat, () => feines.afegeix(com));
  }

  Future<void> _treu(BuildContext context, WidgetRef ref) async {
    final estat = ref.read(sessioEvoProvider).estat;
    final feines = ref.read(feinesEscenesProvider);
    final ultima = estat.nombreEscenes;
    if (await confirma(
          context,
          titol: TextosV3.treure(
            estat.escenes[ultima]?.nomVisible ?? 'Escena $ultima',
          ),
          detall: TextosV3.treureEscenaDetall,
          accio: TextosV3.treuLa,
        ) &&
        context.mounted) {
      await intenta(context, estat, feines.treuUltima);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    final estat = sessio.estat;
    final n = estat.nombreEscenes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var s = 1; s <= n; s++)
              Pastilla(
                estat.escenes[s]?.etiqueta ?? 'Escena $s',
                triada: s == sessio.escena,
                onTap: () => intenta(
                  context,
                  estat,
                  () => ref.read(sessioEvoProvider.notifier).mostraEscena(s),
                ),
              ),
            if (n < estat.maxEscenes)
              IconButton.outlined(
                tooltip: TextosV3.afegeixEscena,
                onPressed: () => _afegeix(context, ref),
                icon: const Icon(Icons.add, size: 22),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(MidesV3.boto),
                  backgroundColor: Colors.white,
                  foregroundColor: ColorsV3.morat,
                  side: const BorderSide(color: ColorsV3.morat),
                ),
              ),
          ],
        ),
        Row(
          children: [
            const Expanded(
              child: Text(TextosV3.esVeuAra, style: EstilsV3.petit),
            ),
            IconButton(
              tooltip: TextosV3.canviaNomEscena,
              color: ColorsV3.morat,
              onPressed: () => _canviaNom(context, ref),
              icon: const Icon(Icons.edit_outlined, size: 22),
            ),
            if (n > 1)
              PopupMenuButton<void>(
                tooltip: TextosV3.mesOpcionsEscena,
                icon: const Icon(Icons.more_vert),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    onTap: () => _treu(context, ref),
                    child: const Text(TextosV3.treuUltimaEscena),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class Pastilla extends StatelessWidget {
  const Pastilla(
    this.text, {
    super.key,
    required this.triada,
    required this.onTap,
  });

  final String text;
  final bool triada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: triada,
    child: Material(
      color: triada ? ColorsV3.morat : Colors.white,
      shape: const StadiumBorder(side: BorderSide(color: ColorsV3.morat)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: triada ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: MidesV3.boto),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                text,
                style: EstilsV3.etiqueta.copyWith(
                  color: triada ? Colors.white : ColorsV3.morat,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
