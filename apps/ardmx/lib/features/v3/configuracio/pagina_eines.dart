import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../dades/feines_escenes.dart';
import '../dades/sessio.dart';

/// Copiar una escena en una altra, o canviar-les de lloc.
class PaginaEines extends ConsumerWidget {
  const PaginaEines({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    final feines = ref.watch(feinesEscenesProvider);
    final estat = sessio.estat;
    final falta = estat.nombreEscenes < 2
        ? TextosV3.calDuesEscenes
        : estat.elements.isEmpty
        ? TextosV3.calLlums
        : null;
    Future<void> fes(
      String titol,
      String? detall,
      String accio,
      Future<void> Function() feina,
    ) async {
      if (!await confirma(
            context,
            titol: titol,
            detall: detall,
            accio: accio,
          ) ||
          !context.mounted) {
        return;
      }
      if (await intenta(context, estat, feina) && context.mounted) {
        avisa(context, TextosV3.fet);
      }
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: MidesV3.ampladaMaxima),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MidesV3.marge,
            12,
            MidesV3.marge,
            24,
          ),
          children: [
            if (falta != null)
              Text(falta, style: EstilsV3.textFluix)
            else ...[
              _DuesEscenes(
                sessio,
                key: const Key('copia'),
                titol: TextosV3.copiaTitol,
                explicacio: TextosV3.copiaExplica,
                icona: Icons.arrow_forward,
                accio: TextosV3.copia,
                onAccio: (a, b) => fes(
                  TextosV3.copiaSegur(
                    sessio.etiquetaEscena(a),
                    sessio.etiquetaEscena(b),
                  ),
                  TextosV3.copiaDetall(sessio.etiquetaEscena(b)),
                  TextosV3.copia,
                  () => feines.copia(a, b),
                ),
              ),
              const SizedBox(height: 14),
              _DuesEscenes(
                sessio,
                key: const Key('bescanvia'),
                titol: TextosV3.bescanviaTitol,
                explicacio: TextosV3.bescanviaExplica,
                icona: Icons.swap_horiz,
                accio: TextosV3.bescanvia,
                onAccio: (a, b) => fes(
                  TextosV3.bescanviaSegur(
                    sessio.etiquetaEscena(a),
                    sessio.etiquetaEscena(b),
                  ),
                  null,
                  TextosV3.bescanvia,
                  () => feines.bescanvia(a, b),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DuesEscenes extends StatefulWidget {
  const _DuesEscenes(
    this.sessio, {
    super.key,
    required this.titol,
    required this.explicacio,
    required this.icona,
    required this.accio,
    required this.onAccio,
  });

  final SessioEvo sessio;
  final String titol, explicacio, accio;
  final IconData icona;
  final void Function(int a, int b) onAccio;

  @override
  State<_DuesEscenes> createState() => _DuesEscenesState();
}

class _DuesEscenesState extends State<_DuesEscenes> {
  int _a = 1, _b = 2;

  @override
  Widget build(BuildContext context) {
    final n = widget.sessio.estat.nombreEscenes;
    // Des d'un altre mòbil se'n poden haver tret.
    final a = _a <= n ? _a : 1, b = _b <= n ? _b : 2;
    Widget tria(int valor, void Function(int) posa) => Expanded(
      child: InputDecorator(
        decoration: const InputDecoration(
          contentPadding: EdgeInsets.symmetric(horizontal: 10),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: valor,
            isExpanded: true,
            itemHeight: null,
            items: [
              for (var s = 1; s <= n; s++)
                DropdownMenuItem(
                  value: s,
                  child: Text(
                    widget.sessio.etiquetaEscena(s),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => posa(v!)),
          ),
        ),
      ),
    );
    return Targeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(widget.titol, style: EstilsV3.nom),
          Text(widget.explicacio, style: EstilsV3.text),
          Row(
            spacing: 8,
            children: [
              tria(a, (v) => _a = v),
              Icon(widget.icona),
              tria(b, (v) => _b = v),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              style: EstilsV3.botoTargeta,
              onPressed: a == b ? null : () => widget.onAccio(a, b),
              child: Text(widget.accio),
            ),
          ),
        ],
      ),
    );
  }
}
