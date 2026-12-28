import 'package:flutter/material.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/textos.dart';
import '../dades/model.dart';

/// Quins canals DMX hi ha ocupats. No és a escala: els 510 canals no hi
/// cabrien, i els forats entre dispositius es veuen més petits.
class BarraCanals extends StatelessWidget {
  const BarraCanals(this.estat, {super.key});

  final EstatEvo estat;

  static const _separacio = 3.0;

  @override
  Widget build(BuildContext context) {
    final trams = <({int a, int b, int? dispositiu})>[];
    var seguent = 1;
    for (final (i, d) in estat.dispositius.indexed) {
      if (d.adreca > seguent) {
        trams.add((a: seguent, b: d.adreca - 1, dispositiu: null));
      }
      trams.add((a: d.adreca, b: d.ultimCanal, dispositiu: i));
      seguent = d.ultimCanal + 1;
    }
    if (seguent <= maxCanals) {
      trams.add((a: seguent, b: maxCanals, dispositiu: null));
    }
    // Un focus de 3 canals s'ha de poder veure al costat d'un de 12.
    final pesos = [
      for (final (i, t) in trams.indexed)
        t.dispositiu != null
            ? (t.b - t.a + 1).clamp(7, 24)
            : i == trams.length - 1
            ? 9
            : (t.b - t.a + 1).clamp(3, 9),
    ];
    final total = pesos.fold(0, (a, b) => a + b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            const Text(TextosV3.canalsOcupats, style: EstilsV3.petit),
            Text('${estat.canalsOcupats} de $maxCanals', style: EstilsV3.petit),
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 44,
            child: LayoutBuilder(
              builder: (context, mida) {
                final util = mida.maxWidth - _separacio * (trams.length - 1);
                return Row(
                  spacing: _separacio,
                  children: [
                    for (final (i, t) in trams.indexed)
                      Expanded(
                        flex: pesos[i],
                        child: _tram(context, t, util * pesos[i] / total),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _tram(
    BuildContext context,
    ({int a, int b, int? dispositiu}) t,
    double amplada,
  ) {
    final d = t.dispositiu;
    final text = d == null
        ? TextosV3.lliures
        : t.a == t.b
        ? '${t.a}'
        : '${t.a}–${t.b}';
    final estil = DefaultTextStyle.of(context).style.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: d == null ? ColorsV3.morat : Colors.white,
    );
    final mesura = TextPainter(
      text: TextSpan(text: text, style: estil),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final hiCap = mesura.width + 4 <= amplada && mesura.height <= 44;
    mesura.dispose();
    return Semantics(
      label: d == null
          ? '${TextosV3.canals(t.a, t.b)} ${TextosV3.lliures}'
          : '${TextosV3.canals(t.a, t.b)}: ${estat.dispositius[d].nom}',
      excludeSemantics: true,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: d == null ? ColorsV3.moratFons : ColorsV3.dispositiu(d),
          borderRadius: BorderRadius.circular(3),
        ),
        // Si no hi cap sencer, val més no posar-hi res: és a la llista.
        child: hiCap ? Text(text, style: estil, softWrap: false) : null,
      ),
    );
  }
}
