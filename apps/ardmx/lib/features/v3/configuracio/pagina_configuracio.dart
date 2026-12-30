import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/textos.dart';
import '../dades/sessio.dart';
import '../menu/menu_principal.dart';

/// Els botons grans cap a cada pantalla de Configuració.
class PaginaConfiguracio extends ConsumerWidget {
  const PaginaConfiguracio({super.key, required this.pantalles});

  final List<({String nom, IconData icona, VoidCallback obre})> pantalles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final que = queFa(ref.watch(sessioEvoProvider));
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: MidesV3.ampladaMaxima),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            MidesV3.marge,
            12,
            MidesV3.marge,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text.rich(
                TextSpan(
                  text: TextosV3.mentreConfigures,
                  children: que == null
                      ? const [TextSpan(text: TextosV3.segueixNoTriat)]
                      : [
                          const TextSpan(text: TextosV3.segueixEn),
                          TextSpan(
                            text: que,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: ColorsV3.text,
                            ),
                          ),
                          const TextSpan(text: '.'),
                        ],
                ),
                style: EstilsV3.textFluix,
              ),
              const SizedBox(height: 18),
              for (var i = 0; i < pantalles.length; i += 2)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        Expanded(child: _Boto(pantalles[i])),
                        Expanded(
                          child: i + 1 < pantalles.length
                              ? _Boto(pantalles[i + 1])
                              : const SizedBox(),
                        ),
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

class _Boto extends StatelessWidget {
  const _Boto(this.p);

  final ({String nom, IconData icona, VoidCallback obre}) p;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: ColorsV3.moratFons,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: p.obre,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 112),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                Icon(p.icona, size: 32, color: ColorsV3.moratFosc),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    p.nom,
                    style: EstilsV3.etiqueta.copyWith(
                      color: ColorsV3.moratFosc,
                    ),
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
