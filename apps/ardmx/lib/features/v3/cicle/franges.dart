import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/textos.dart';
import '../dades/cataleg.dart';
import '../dades/corbes.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import '../escenes/llum.dart';
import 'temps_cicle.dart';

/// El color de tots els llums al llarg del cicle, amb la transició de cadascun
/// i una ratlla on és ara.
class FrangesCicle extends ConsumerWidget {
  const FrangesCicle({super.key, required this.posicio});

  final ValueListenable<Posicio> posicio;

  static const _alcada = 22.0, _espai = 4.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Preguntar cada segon què fa el cicle no ha de tornar a pintar això.
    ref.watch(sessioEvoProvider.select((s) => (s.estat, s.escenesPendents)));
    final sessio = ref.read(sessioEvoProvider);
    final estat = sessio.estat;
    final durades = sessio.durades;
    final elements = estat.elements.toList();
    if (elements.isEmpty) {
      return const Text(TextosV3.capLlum, style: EstilsV3.textFluix);
    }
    if (durades.isEmpty) {
      return const Text(TextosV3.llegintEscena, style: EstilsV3.textFluix);
    }
    final lletra = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, mida) {
        final noms = lletra
            .scale(96)
            .clamp(0, mida.maxWidth * .4)
            .roundToDouble();
        final alcada = lletra.scale(_alcada).clamp(_alcada, 40.0);
        Widget fila(Widget nom, Widget franja) => SizedBox(
          height: alcada,
          child: Row(
            children: [
              SizedBox(width: noms, child: nom),
              Expanded(child: franja),
            ],
          ),
        );
        return Stack(
          children: [
            Column(
              spacing: _espai,
              children: [
                fila(const SizedBox(), _Trams(durades)),
                for (final e in elements)
                  fila(
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        e.nomVisible,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Semantics(
                      image: true,
                      label: TextosV3.franjaCicle(e.nomVisible),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: _FranjaCicle(e, durades, [
                            for (var s = 1; s <= estat.nombreEscenes; s++)
                              _pas(sessio, e, s),
                          ]),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Positioned.fill(
              left: noms,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _Ratlla(posicio, durades.reduce((a, b) => a + b)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static _Pas? _pas(SessioEvo sessio, ElementEvo e, int escena) {
    final id = (element: e.id, escena: escena);
    final v = sessio.valors(id), t = sessio.transicio(id);
    return v == null || t == null ? null : (finals: v.finals(e), transicio: t);
  }
}

/// Els valors finals d'una escena i la transició cap a la següent.
typedef _Pas = ({List<int> finals, Transicio transicio});

/// Les escenes numerades, i entremig les transicions.
class _Trams extends StatelessWidget {
  const _Trams(this.durades);

  final List<int> durades;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, d) in durades.indexed)
        Expanded(
          flex: d,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: i.isEven ? ColorsV3.morat : const Color(0xFFCFC2EC),
              borderRadius: BorderRadius.circular(4),
            ),
            child: i.isOdd
                ? null
                : LayoutBuilder(
                    builder: (_, mida) => mida.maxWidth < 9
                        ? const SizedBox()
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${i ~/ 2 + 1}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                  ),
          ),
        ),
    ],
  );
}

class _FranjaCicle extends CustomPainter {
  const _FranjaCicle(this.element, this.durades, this.passos);

  final ElementEvo element;
  final List<int> durades;

  /// Un per escena; null si encara no s'ha llegit.
  final List<_Pas?> passos;

  @override
  void paint(Canvas canvas, Size size) {
    const pas = 2.0;
    final total = durades.reduce((a, b) => a + b);
    final pinzell = Paint()..isAntiAlias = false;
    var fase = 0, inici = 0;
    for (var x = 0.0; x < size.width; x += pas) {
      final t = (x + pas / 2) / size.width * total;
      while (fase + 1 < durades.length && t >= inici + durades[fase]) {
        inici += durades[fase++];
      }
      pinzell.color = _color(fase, ((t - inici) / durades[fase]).clamp(0, 1));
      canvas.drawRect(Rect.fromLTWH(x, 0, pas, size.height), pinzell);
    }
  }

  Color _color(int fase, double tros) {
    final ara = passos[fase ~/ 2];
    final despres = passos[(fase ~/ 2 + 1) % passos.length];
    if (ara == null || despres == null) return ColorsV3.senseLlum;
    if (fase.isEven) return colorQueSurt(element, ara.finals);
    final progres = (tros * progresComplet).round();
    return colorQueSurt(element, [
      for (final (i, v) in ara.finals.indexed)
        interpola(v, despres.finals[i], progres, ara.transicio),
    ]);
  }

  @override
  bool shouldRepaint(_FranjaCicle vell) => true;
}

class _Ratlla extends CustomPainter {
  _Ratlla(this.posicio, this.total) : super(repaint: posicio);

  final ValueListenable<Posicio> posicio;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final x = (posicio.value.temps / total).clamp(0, 1) * (size.width - 2);
    canvas.drawRect(
      Rect.fromLTWH(x, 0, 2, size.height),
      Paint()..color = ColorsV3.text,
    );
    // Una vora clara perquè es vegi també a sobre del negre.
    canvas.drawRect(
      Rect.fromLTWH(x + 2, 0, 1, size.height),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_Ratlla vell) =>
      vell.posicio != posicio || vell.total != total;
}
