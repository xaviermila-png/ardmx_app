import 'package:flutter/material.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/textos.dart';

/// Quins interruptors van a ON per a una adreça: l'1 val 1, el 2 val 2, el 3
/// val 4... fins al 9, que val 256.
List<int> dipsAOn(int adreca) => [
  for (var i = 0; i < 9; i++)
    if (adreca & (1 << i) != 0) i + 1,
];

/// Com han d'estar els interruptors de l'aparell per a una adreça. Com a la
/// majoria de DIP, OFF és a dalt i ON a baix.
class InterruptorsDip extends StatelessWidget {
  const InterruptorsDip(this.adreca, {super.key});

  final int adreca;

  @override
  Widget build(BuildContext context) {
    final on = dipsAOn(adreca);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const Text(TextosV3.dipTitol, style: EstilsV3.etiqueta),
        // El text de sota ja diu el mateix que el dibuix.
        ExcludeSemantics(
          child: Align(
            alignment: Alignment.centerLeft,
            // Com a l'aparell: la mida del dibuix no depèn de la lletra.
            child: MediaQuery.withNoTextScaling(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 380),
                padding: const EdgeInsets.fromLTRB(10, 10, 6, 6),
                decoration: BoxDecoration(
                  color: ColorsV3.dip,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    const SizedBox(
                      height: _alcada,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('OFF', style: _lletra),
                          Text('ON', style: _lletra),
                        ],
                      ),
                    ),
                    for (var n = 1; n <= 9; n++)
                      Expanded(child: _Interruptor(n, on.contains(n))),
                  ],
                ),
              ),
            ),
          ),
        ),
        Text(TextosV3.dipPosicio(on), style: EstilsV3.text),
        const Text(TextosV3.dipDeu, style: EstilsV3.petit),
      ],
    );
  }
}

const _alcada = 46.0;

const _lletra = TextStyle(
  fontSize: 12,
  height: 1.3,
  fontWeight: FontWeight.w600,
  color: Colors.white,
);

class _Interruptor extends StatelessWidget {
  const _Interruptor(this.numero, this.on);

  final int numero;
  final bool on;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 4,
    children: [
      Container(
        key: Key('dip$numero-${on ? 'on' : 'off'}'),
        width: 20,
        height: _alcada,
        padding: const EdgeInsets.all(2),
        alignment: on ? Alignment.bottomCenter : Alignment.topCenter,
        decoration: BoxDecoration(
          color: Colors.black45,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Container(
          height: 20,
          decoration: BoxDecoration(
            color: on ? Colors.white : Colors.white54,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
      Text('$numero', style: _lletra),
    ],
  );
}
