import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/textos.dart';
import '../dades/corbes.dart';
import '../dades/model.dart';
import 'llum.dart';

/// El color que fa un llum. En tocar-lo s'obre el control. [color] null: encara
/// no s'ha llegit.
class CercleLlum extends StatelessWidget {
  const CercleLlum({
    super.key,
    required this.color,
    required this.nom,
    required this.onTap,
  });

  final Color? color;
  final String nom;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: TextosV3.obreControl(nom),
    excludeSemantics: true,
    onTap: onTap,
    child: InkResponse(
      onTap: onTap,
      radius: MidesV3.boto / 2,
      child: SizedBox.square(
        dimension: MidesV3.boto,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: MostraColor(color: color, forma: const CircleBorder()),
        ),
      ),
    ),
  );
}

/// Un color amb vora blanca i ratlla fina: es distingeix també si és blanc o
/// negre.
class MostraColor extends StatelessWidget {
  const MostraColor({super.key, required this.color, required this.forma});

  final Color? color;
  final OutlinedBorder forma;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: Colors.white,
      shape: forma.copyWith(side: const BorderSide(color: ColorsV3.voraCamp)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(3),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: color ?? ColorsV3.senseLlum,
          shape: forma,
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

/// Un nom i, en petit i entre parèntesis, un detall.
class NomIDetall extends StatelessWidget {
  const NomIDetall(
    this.nom,
    this.detall, {
    super.key,
    this.estil = EstilsV3.camp,
  });

  final String nom;
  final String? detall;
  final TextStyle estil;

  @override
  Widget build(BuildContext context) => detall == null
      ? Text(nom, style: estil)
      : Wrap(
          spacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Ben junt: amb tres xifres ha de cabre en una línia.
            Text(nom, style: estil.copyWith(letterSpacing: 0)),
            Text(
              '($detall)',
              style: EstilsV3.petit.copyWith(fontSize: 11, letterSpacing: 0),
            ),
          ],
        );
}

/// Un control lliscant de 0 a 100 amb el text a sobre. [onCanvi] només es
/// crida quan el número canvia de debò.
class Lliscant extends StatelessWidget {
  const Lliscant({
    super.key,
    required this.nom,
    required this.text,
    required this.valor,
    required this.onCanvi,
    this.estil = EstilsV3.camp,
    this.estilText,
    this.detall,
    this.onNom,
  });

  final String nom;

  /// El valor, com s'ha de llegir.
  final String text;
  final int valor;
  final void Function(int) onCanvi;
  final TextStyle estil;
  final TextStyle? estilText;

  /// En petit, al costat del nom.
  final String? detall;

  /// Què passa en tocar el nom.
  final VoidCallback? onNom;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onNom,
                child: NomIDetall(nom, detall, estil: estil),
              ),
            ),
            Text(text, style: estilText ?? estil),
          ],
        ),
        SizedBox(
          height: 40,
          child: Slider(
            max: 100,
            value: valor.clamp(0, 100).toDouble(),
            semanticFormatterCallback: (_) => text,
            onChanged: (v) {
              if (v.round() != valor) onCanvi(v.round());
            },
          ),
        ),
      ],
    ),
  );
}

/// Tria només el color: el to, al voltant, i com és de viu, cap a fora.
class RodaColor extends StatelessWidget {
  const RodaColor({super.key, required this.triat, required this.onTria});

  /// null: cap color encara.
  final ToSaturacio? triat;
  final void Function(ToSaturacio) onTria;

  static const mida = 240.0;
  static const _punt = 34.0;

  void _toca(Offset p) {
    const r = mida / 2;
    final d = p - const Offset(r, r);
    onTria((
      to: (atan2(d.dx, -d.dy) * 180 / pi + 360) % 360,
      saturacio: min(1, d.distance / r),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = triat;
    final angle = (t?.to ?? 0) * pi / 180;
    final radi = (t?.saturacio ?? 0) * mida / 2;
    return Semantics(
      label: TextosV3.roda,
      child: SizedBox.square(
        dimension: mida,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Només el cercle: a les puntes es pot fer lliscar la pantalla.
            ClipOval(
              child: RawGestureDetector(
                gestures: {
                  // El dit és de la roda des que la toca.
                  EagerGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        EagerGestureRecognizer
                      >(EagerGestureRecognizer.new, (_) {}),
                },
                child: Listener(
                  key: const Key('roda'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (e) => _toca(e.localPosition),
                  onPointerMove: (e) => _toca(e.localPosition),
                  child: const CustomPaint(
                    size: Size.square(mida),
                    painter: _Roda(),
                  ),
                ),
              ),
            ),
            if (t != null)
              Positioned(
                left: mida / 2 + radi * sin(angle) - _punt / 2,
                top: mida / 2 - radi * cos(angle) - _punt / 2,
                child: IgnorePointer(
                  child: Container(
                    width: _punt,
                    height: _punt,
                    padding: const EdgeInsets.all(1),
                    decoration: const BoxDecoration(
                      color: ColorsV3.text,
                      shape: BoxShape.circle,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _color(t),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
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

Color _color(ToSaturacio c) {
  final [r, g, b] = canalsDe(c);
  return Color.fromARGB(255, r, g, b);
}

class _Roda extends CustomPainter {
  const _Roda();

  @override
  void paint(Canvas canvas, Size size) {
    final tot = Offset.zero & size;
    canvas
      ..drawOval(
        tot,
        Paint()
          ..shader = const SweepGradient(
            colors: [
              Color(0xFFFF0000),
              Color(0xFFFFFF00),
              Color(0xFF00FF00),
              Color(0xFF00FFFF),
              Color(0xFF0000FF),
              Color(0xFFFF00FF),
              Color(0xFFFF0000),
            ],
            // El vermell, a dalt.
            transform: GradientRotation(-pi / 2),
          ).createShader(tot),
      )
      ..drawOval(
        tot,
        Paint()
          ..shader = const RadialGradient(
            colors: [Colors.white, Color(0x00FFFFFF)],
          ).createShader(tot),
      );
  }

  @override
  bool shouldRepaint(_Roda vell) => false;
}

/// Els colors que més es fan servir en un pessebre.
class ColorsPreparats extends StatelessWidget {
  const ColorsPreparats({super.key, required this.onTria});

  final void Function(ToSaturacio) onTria;

  static const colors = <(String, ToSaturacio)>[
    ('Foc', (to: 22, saturacio: .92)),
    ('Espelma', (to: 34, saturacio: .7)),
    ('Sol', (to: 45, saturacio: .3)),
    ('Lluna', (to: 215, saturacio: .3)),
    ('Nit', (to: 236, saturacio: 1)),
  ];

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceAround,
    spacing: 4,
    children: [
      for (final (nom, c) in colors)
        InkWell(
          onTap: () => onTria(c),
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 54, minHeight: 62),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _color(c),
                    shape: BoxShape.circle,
                    border: Border.all(color: ColorsV3.voraCamp),
                  ),
                ),
                Text(nom, style: EstilsV3.petit.copyWith(fontSize: 13)),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Com canvia el llum durant la transició, amb els mateixos càlculs que l'EVO.
class FranjaTransicio extends StatelessWidget {
  const FranjaTransicio({
    super.key,
    required this.element,
    required this.de,
    required this.a,
    required this.transicio,
  });

  final ElementEvo element;

  /// Valors finals de les dues escenes.
  final List<int> de, a;
  final Transicio transicio;

  @override
  Widget build(BuildContext context) => Semantics(
    label: TextosV3.franja,
    image: true,
    child: Container(
      height: 40,
      clipBehavior: Clip.antiAlias,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: ColorsV3.voraCamp),
        borderRadius: BorderRadius.circular(10),
      ),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
      child: CustomPaint(
        size: Size.infinite,
        painter: _Franja(element, de, a, transicio),
      ),
    ),
  );
}

class _Franja extends CustomPainter {
  const _Franja(this.element, this.de, this.a, this.transicio);

  final ElementEvo element;
  final List<int> de, a;
  final Transicio transicio;

  @override
  void paint(Canvas canvas, Size size) {
    const pas = 2.0;
    final pinzell = Paint()..isAntiAlias = false;
    for (var x = 0.0; x < size.width; x += pas) {
      final progres = (x / (size.width - pas) * progresComplet).round();
      pinzell.color = colorQueSurt(element, [
        for (final (i, v) in de.indexed) interpola(v, a[i], progres, transicio),
      ]);
      canvas.drawRect(Rect.fromLTWH(x, 0, pas, size.height), pinzell);
    }
  }

  @override
  bool shouldRepaint(_Franja vell) => true;
}
