import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/textos.dart';
import '../dades/cataleg.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import '../escenes/llum.dart';
import 'forma_llum.dart';
import 'quant_dura.dart';
import 'temps_cicle.dart';

const _ombra = Color(0xFFF1EDFA);
const _separador = Color(0xFFE4DFEE);
const _contorn = Color(0xFF4A4458);
const _xifres = TextStyle(
  fontSize: 12,
  height: 1.25,
  color: ColorsV3.textFluix,
  fontFeatures: [FontFeature.tabularFigures()],
);

/// Un rengle del gràfic: a l'esquerra [cap] i a la dreta [dibuix], que té tota
/// l'amplada del cicle. Els que [creixen] es reparteixen l'espai que sobra.
typedef Rengle = ({
  double alcada,
  bool creix,
  Widget cap,
  CustomPainter dibuix,
});

/// Rengles amb un títol a sobre.
typedef GrupRengles = ({String titol, List<Rengle> rengles});

/// Quanta llum fa cada llum al llarg del cicle, amb una ratlla on és ara. Amb
/// el cicle aturat, la ratlla es pot moure amb el dit: només es mira.
class GraficCicle extends ConsumerStatefulWidget {
  const GraficCicle({
    super.key,
    required this.posicio,
    required this.tocat,
    this.pantallaSencera = false,
    this.onGira,
  });

  final ValueListenable<Posicio> posicio;

  /// On s'ha posat la ratlla amb el dit, en dècimes de segon, o null. És de la
  /// pàgina perquè no es perdi en desplaçar-la o en girar el mòbil.
  final ValueNotifier<int?> tocat;

  /// Ocupa tota l'alçada: les escenes i els temps es queden fixos, i els
  /// rengles es desplacen.
  final bool pantallaSencera;

  /// Si no és null, hi ha un botó per posar-lo de costat.
  final VoidCallback? onGira;

  /// Si no, no hi ha res per dibuixar.
  static bool esPot(SessioEvo s) => s.durades.isNotEmpty;

  @override
  ConsumerState<GraficCicle> createState() => _GraficCicleState();
}

class _GraficCicleState extends ConsumerState<GraficCicle> {
  EstatEvo? _estat;
  Map<int, EscenaEvo>? _escenes;
  Map<IdElement, FormaLlum> _formes = const {};

  /// La part del cicle que s'està canviant de durada.
  final _part = ValueNotifier<int?>(null);
  final _rengles = ScrollController();

  @override
  void dispose() {
    _part.dispose();
    _rengles.dispose();
    super.dispose();
  }

  void _obrePart(int part) {
    _part.value = part;
    obreQuantDura(context, _part);
  }

  /// Preguntar cada segon què fa el cicle no ha de tornar a calcular les formes.
  void _calcula(SessioEvo sessio) {
    if (identical(_estat, sessio.estat) &&
        identical(_escenes, sessio.escenesPendents)) {
      return;
    }
    _estat = sessio.estat;
    _escenes = sessio.escenesPendents;
    _formes = {
      for (final e in sessio.estat.elements) e.id: FormaLlum.de(sessio, e),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(
      sessioEvoProvider.select(
        (s) => (s.estat, s.escenesPendents, s.cicle.girant),
      ),
    );
    final sessio = ref.read(sessioEvoProvider);
    if (!GraficCicle.esPot(sessio)) {
      return const Text(TextosV3.llegintEscena, style: EstilsV3.textFluix);
    }
    _calcula(sessio);
    final durades = sessio.durades;
    final total = durades.reduce((a, b) => a + b);
    final aturat = !sessio.cicle.girant;
    final quan = Listenable.merge([widget.posicio, widget.tocat]);
    int ara() => min(
      total,
      (aturat ? widget.tocat.value : null) ?? widget.posicio.value.temps,
    );
    final moment = ListenableBuilder(
      listenable: quan,
      builder: (_, _) => Text(
        TextosV3.alMoment(rellotge(ara())),
        style: EstilsV3.petit.copyWith(
          color: ColorsV3.text,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
    final grafic = LayoutBuilder(
      builder: (context, mida) =>
          _grafic(context, mida, sessio, total, aturat, quan, ara, moment),
    );
    if (widget.pantallaSencera) return grafic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(
              TextosV3.comCanvia,
              style: EstilsV3.subtitol.copyWith(fontSize: 18),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                moment,
                if (widget.onGira case final gira?)
                  IconButton(
                    tooltip: TextosV3.deCostat,
                    onPressed: gira,
                    color: ColorsV3.morat,
                    icon: const Icon(Icons.screen_rotation),
                  ),
              ],
            ),
          ],
        ),
        SizedBox(height: widget.onGira == null ? 12 : 4),
        grafic,
        const SizedBox(height: 10),
        Text(
          _formes.values.any((f) => f.perLlegir.isNotEmpty)
              ? '${TextosV3.graficExplica} ${TextosV3.graficPerLlegir}'
              : TextosV3.graficExplica,
          style: EstilsV3.petit,
        ),
        const SizedBox(height: 4),
        const Text(TextosV3.graficDurades, style: EstilsV3.petit),
      ],
    );
  }

  Widget _grafic(
    BuildContext context,
    BoxConstraints mida,
    SessioEvo sessio,
    int total,
    bool aturat,
    Listenable quan,
    int Function() ara,
    Widget moment,
  ) {
    final sencera = widget.pantallaSencera;
    final escala = MediaQuery.textScalerOf(context);
    final durades = sessio.durades;
    final noms = escala
        .scale(sencera ? 172 : 92)
        .clamp(0, mida.maxWidth * (sencera ? .32 : .4))
        .roundToDouble();
    final amplada = mida.maxWidth - noms;
    // De costat tot és més petit, perquè hi càpiguen més llums.
    final barra =
        (sencera
                ? escala.scale(32).clamp(32, 46)
                : escala.scale(38).clamp(38, 56))
            .toDouble();
    final peu = escala.scale(sencera ? 16 : 18).ceilToDouble();
    final titol = escala.scale(17).ceilToDouble() + (sencera ? 1 : 12);

    final grups = _llums(sessio, escala, quan, ara);
    var extra = 0.0;
    if (sencera) {
      final rengles = grups.expand((g) => g.rengles);
      final ocupat = rengles.fold(titol * grups.length, (a, r) => a + r.alcada);
      final creixen = rengles.where((r) => r.creix).length;
      if (creixen > 0) {
        extra = ((mida.maxHeight - barra - peu - ocupat) / creixen)
            .floorToDouble()
            .clamp(0, 72);
      }
    }
    final ombres = _Ombres(durades, total);
    final files = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (grups.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(TextosV3.capLlum, style: EstilsV3.textFluix),
          ),
        for (final g in grups) ...[
          SizedBox(
            height: titol,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: EdgeInsets.only(bottom: sencera ? 0 : 3),
                child: Text(
                  g.titol,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: sencera ? 12 : 13,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: ColorsV3.moratFosc,
                  ),
                ),
              ),
            ),
          ),
          for (final r in g.rengles)
            Container(
              height: r.alcada + (r.creix ? extra : 0),
              foregroundDecoration: const BoxDecoration(
                border: Border(top: BorderSide(color: _separador)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: noms,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: r.cap,
                    ),
                  ),
                  Expanded(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: ombres,
                        foregroundPainter: r.dibuix,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
    final capcalera = SizedBox(
      height: barra,
      child: Row(
        children: [
          SizedBox(
            width: noms,
            child: sencera
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(fit: BoxFit.scaleDown, child: moment),
                  )
                : null,
          ),
          Expanded(child: _Trams(sessio, _part, _obrePart)),
        ],
      ),
    );
    final temps = Padding(
      padding: EdgeInsets.only(left: noms),
      child: SizedBox(
        height: peu,
        child: CustomPaint(
          painter: _Temps(
            durades,
            total,
            DefaultTextStyle.of(context).style.merge(_xifres),
            escala,
          ),
        ),
      ),
    );

    void posa(double x) => widget.tocat.value = ((x - noms) / amplada * total)
        .round()
        .clamp(0, total);

    /// La barra és baixa: també val tocar una mica a sota.
    void toca(Offset p) {
      if (p.dx < noms) return;
      if (p.dy > barra + 8) {
        if (aturat) posa(p.dx);
        return;
      }
      final t = (p.dx - noms) / amplada * total;
      var part = 0, fi = durades.first;
      while (t >= fi && part + 1 < durades.length) {
        fi += durades[++part];
      }
      _obrePart(part);
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      // Només de costat: amunt i avall es desplaça la pantalla.
      onTapUp: (d) => toca(d.localPosition),
      onHorizontalDragUpdate: aturat ? (d) => posa(d.localPosition.dx) : null,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: sencera ? MainAxisSize.max : MainAxisSize.min,
            children: [
              capcalera,
              if (sencera)
                Expanded(
                  // Es desplacen els llums; les escenes i els temps, no.
                  child: RawScrollbar(
                    controller: _rengles,
                    thumbVisibility: true,
                    thickness: 5,
                    radius: const Radius.circular(3),
                    thumbColor: const Color(0x995E35B1),
                    child: SingleChildScrollView(
                      controller: _rengles,
                      child: files,
                    ),
                  ),
                )
              else
                files,
              temps,
            ],
          ),
          Positioned(
            left: noms,
            right: 0,
            top: barra,
            bottom: peu,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  key: const Key('ratlla'),
                  painter: _Ratlla(quan, () => ara() / total),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<GrupRengles> _llums(
    SessioEvo sessio,
    TextScaler escala,
    Listenable quan,
    int Function() ara,
  ) {
    final petit = widget.pantallaSencera;
    final apagat = petit
        ? max(16.0, escala.scale(13.75).ceilToDouble() + 2)
        : max(26.0, escala.scale(17.5).ceilToDouble() + 8);
    final ences = petit
        ? max(23.0, escala.scale(16.25).ceilToDouble() + 4)
        : max(48.0, escala.scale(32.5).ceilToDouble() + 10);
    return [
      for (final d in sessio.estat.dispositius)
        if (d.elements.isNotEmpty)
          (
            titol: d.nom,
            rengles: [
              for (final e in d.elements)
                if (_formes[e.id] case final forma?)
                  (
                    alcada: forma.mai ? apagat : ences,
                    creix: !forma.mai,
                    cap: _Cap(forma, quan, ara, enUnaLinia: petit),
                    dibuix: SiluetaLlum(forma),
                  ),
            ],
          ),
    ];
  }
}

/// El nom del llum i, a sota o al costat, quanta llum fa on hi ha la ratlla.
class _Cap extends StatelessWidget {
  const _Cap(this.forma, this.quan, this.ara, {required this.enUnaLinia});

  final FormaLlum forma;
  final Listenable quan;
  final int Function() ara;
  final bool enUnaLinia;

  static String _text(int? nivell) => switch (nivell) {
    null => '–',
    1 => '<1 %',
    final n => '${percent(n)} %',
  };

  @override
  Widget build(BuildContext context) {
    final nom = forma.element.nomVisible;
    final textNom = Text(
      nom,
      semanticsLabel: forma.mai ? '$nom, 0 %' : null,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: !enUnaLinia
            ? 14
            : forma.mai
            ? 11
            : 13,
        height: 1.25,
        color: forma.mai ? const Color(0xFF6B6877) : ColorsV3.text,
      ),
    );
    final textAra = forma.mai
        ? null
        : ListenableBuilder(
            listenable: quan,
            builder: (_, _) =>
                Text(_text(forma.nivell(ara())), maxLines: 1, style: _xifres),
          );
    return MergeSemantics(
      child: enUnaLinia
          ? Row(
              spacing: 6,
              children: [
                Expanded(child: textNom),
                ?textAra,
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [textNom, ?textAra],
            ),
    );
  }
}

/// Les escenes numerades, i entremig les transicions, amb el que dura cada part
/// si hi cap. El toc el rep el gràfic; aquí, només el dels lectors de pantalla.
class _Trams extends StatelessWidget {
  const _Trams(this.sessio, this.triat, this.onTria);

  final SessioEvo sessio;
  final ValueListenable<int?> triat;
  final void Function(int part) onTria;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: triat,
      builder: (_, ara, _) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, d) in sessio.durades.indexed)
            Expanded(
              key: ValueKey('part $i'),
              flex: d,
              child: Semantics(
                button: true,
                label: '${nomPart(sessio, i)}, ${textDurada(d)}',
                onTap: () => onTria(i),
                excludeSemantics: true,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  foregroundDecoration: i == ara
                      ? BoxDecoration(
                          border: Border.all(color: ColorsV3.text, width: 2),
                          borderRadius: BorderRadius.circular(5),
                        )
                      : null,
                  decoration: BoxDecoration(
                    color: i.isEven ? ColorsV3.morat : const Color(0xFFCFC2EC),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: LayoutBuilder(
                    builder: (context, mida) =>
                        _text(context, i, d, mida.maxWidth),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static const _gran = TextStyle(
    fontSize: 12.5,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );
  static const _petit = TextStyle(fontSize: 11, height: 1.2);

  /// «E1 (13 s)» i, a sota, com es diu l'escena. Si no hi cap, «E1» i el temps
  /// a sota. Una transició, només el temps.
  Widget _text(BuildContext context, int i, int durada, double ample) {
    final escala = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    final lloc = ample - 6;
    bool cap(List<TextSpan> trossos) {
      final p = TextPainter(
        text: TextSpan(style: base, children: trossos),
        textScaler: escala,
        textDirection: TextDirection.ltr,
      )..layout();
      final hiCap = p.width <= lloc;
      p.dispose();
      return hiCap;
    }

    final quant = textDuradaCurta(durada);
    final linies = <List<TextSpan>>[];
    if (i.isOdd) {
      final temps = [TextSpan(text: quant, style: _petit)];
      if (cap(temps)) linies.add(temps);
    } else {
      final numero = TextSpan(text: 'E${i ~/ 2 + 1}', style: _gran);
      final temps = TextSpan(text: '($quant)', style: _petit);
      final nom = sessio.escenaEvo(i ~/ 2 + 1)?.nom ?? '';
      final junts = [numero, const TextSpan(text: ' ', style: _petit), temps];
      if (cap(junts)) {
        linies.add(junts);
        if (nom.isNotEmpty) linies.add([TextSpan(text: nom, style: _petit)]);
      } else if (cap([numero])) {
        linies.add([numero]);
        if (cap([temps])) linies.add([temps]);
      }
    }
    if (linies.isEmpty) return const SizedBox();
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: lloc),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in linies)
                Text.rich(
                  TextSpan(children: l),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: i.isEven ? Colors.white : ColorsV3.moratFosc,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// On hi ha transicions.
class _Ombres extends CustomPainter {
  const _Ombres(this.durades, this.total);

  final List<int> durades;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final pinzell = Paint()..color = _ombra;
    var inici = 0;
    for (final (i, d) in durades.indexed) {
      if (i.isOdd) {
        canvas.drawRect(
          Rect.fromLTRB(
            inici / total * size.width,
            0,
            (inici + d) / total * size.width,
            size.height,
          ),
          pinzell,
        );
      }
      inici += d;
    }
  }

  @override
  bool shouldRepaint(_Ombres vell) => !listEquals(vell.durades, durades);
}

class SiluetaLlum extends CustomPainter {
  const SiluetaLlum(this.forma);

  final FormaLlum forma;

  /// L'espai de dalt i l'alçada mínima si fa una mica de llum.
  static const _dalt = 4.0, _filet = 2.5;

  /// L'alçada de cada punt. El que hi afegeix el filet es reparteix per tota la
  /// transició: així el pendent és recte fins a baix, sense cap esglaó.
  @visibleForTesting
  static List<double> alcades(List<PuntLlum> tram, double maxim) {
    double extra(PuntLlum p) =>
        p.nivell == 0 ? 0 : max(0, _filet - p.nivell / 255 * maxim);
    final surt = <double>[];
    var abans = tram.first, despres = tram.first;
    for (final (i, p) in tram.indexed) {
      if (p.quiet) {
        abans = p;
        despres = tram.skip(i + 1).firstWhere((q) => q.quiet, orElse: () => p);
      }
      final llarg = despres.x - abans.x;
      final k = llarg == 0 ? 0.0 : (p.x - abans.x) / llarg;
      surt.add(
        p.nivell / 255 * maxim +
            extra(abans) +
            (extra(despres) - extra(abans)) * k,
      );
    }
    return surt;
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final (de, a) in forma.perLlegir) {
      canvas.drawRect(
        Rect.fromLTRB(de * size.width, _dalt, a * size.width, size.height),
        Paint()..color = ColorsV3.senseLlum,
      );
    }
    if (forma.mai) return;
    // La línia de sota hi ha de cabre sencera.
    final baix = size.height - .75;
    for (final tram in forma.trams) {
      final punts = [
        for (final (i, h) in alcades(tram, baix - _dalt).indexed)
          Offset(tram[i].x * size.width, baix - h),
      ];
      final linia = Path()..addPolygon(punts, false);
      if (_pintura(tram, size.width) case final pintura?) {
        canvas.drawPath(
          Path.from(linia)
            ..lineTo(tram.last.x * size.width, baix)
            ..lineTo(tram.first.x * size.width, baix)
            ..close(),
          pintura,
        );
      }
      canvas.drawPath(
        linia,
        Paint()
          ..color = _contorn
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  static Paint? _pintura(List<PuntLlum> tram, double amplada) {
    final parades = colorsTram(tram);
    if (parades.isEmpty) return null;
    if (parades.length == 1) return Paint()..color = parades.single.$2;
    return Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(amplada, 0),
        [for (final p in parades) p.$2],
        [for (final p in parades) p.$1],
      );
  }

  @override
  bool shouldRepaint(SiluetaLlum vell) => vell.forma != forma;
}

/// Els colors d'un tram, sense repetits. On no fa llum, el color del costat:
/// si hi hagués negre, embrutaria la pujada.
@visibleForTesting
List<(double, Color)> colorsTram(List<PuntLlum> tram) {
  final tots = <(double, Color)>[];
  Color? darrer;
  for (final (i, p) in tram.indexed) {
    Color? c = p.color;
    if (c == null) {
      if (i > 0 && tram[i - 1].color != null) {
        c = darrer;
      } else if (i + 1 < tram.length) {
        c = tram[i + 1].color;
      }
    }
    if (c == null) continue;
    // Els arrodoniments fan ballar una mica el color: que no es vegi a ratlles.
    if (darrer case final d? when _gairebeIguals(c, d)) c = d;
    darrer = c;
    tots.add((p.x, c));
  }
  if (tots.every((p) => p.$2 == tots.first.$2)) return tots.take(1).toList();
  return [
    for (final (i, p) in tots.indexed)
      if (i == 0 ||
          i + 1 == tots.length ||
          tots[i - 1].$2 != p.$2 ||
          tots[i + 1].$2 != p.$2)
        p,
  ];
}

bool _gairebeIguals(Color a, Color b) =>
    max((a.r - b.r).abs(), max((a.g - b.g).abs(), (a.b - b.b).abs())) <=
    4.5 / 255;

/// Quan s'acaba cada escena, sense que els textos es trepitgin.
class _Temps extends CustomPainter {
  const _Temps(this.durades, this.total, this.estil, this.escala);

  final List<int> durades;
  final int total;
  final TextStyle estil;
  final TextScaler escala;

  @override
  void paint(Canvas canvas, Size size) {
    final ocupats = <(double, double)>[];
    void posa(int t) {
      final text = TextPainter(
        text: TextSpan(text: rellotge(t), style: estil),
        textScaler: escala,
        textDirection: TextDirection.ltr,
      )..layout();
      final double x = (t / total * size.width - text.width / 2).clamp(
        0.0,
        max(0.0, size.width - text.width),
      );
      final fi = x + text.width;
      if (ocupats.every((o) => fi + 6 <= o.$1 || x >= o.$2 + 6)) {
        ocupats.add((x, fi));
        text.paint(canvas, Offset(x, size.height - text.height));
      }
      text.dispose();
    }

    // Primer els dos extrems, que hi han de ser sempre.
    posa(0);
    posa(total);
    var t = 0;
    for (final (i, d) in durades.indexed) {
      t += d;
      if (i.isEven) posa(t);
    }
  }

  @override
  bool shouldRepaint(_Temps vell) =>
      !listEquals(vell.durades, durades) ||
      vell.estil != estil ||
      vell.escala != escala;
}

/// Una de sola per a tots els rengles.
class _Ratlla extends CustomPainter {
  _Ratlla(Listenable quan, this.on) : super(repaint: quan);

  /// De 0 a 1.
  final double Function() on;

  @override
  void paint(Canvas canvas, Size size) {
    final x = (on() * size.width).clamp(1.0, size.width - 1);
    final pinzell = Paint()
      ..color = ColorsV3.text
      ..strokeWidth = 2;
    for (var y = 0.0; y < size.height; y += 8) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, min(y + 5, size.height)),
        pinzell,
      );
    }
  }

  @override
  bool shouldRepaint(_Ratlla vell) => true;
}
