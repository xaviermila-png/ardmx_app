import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comunicacio/errors.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';

/// On és el cicle: la fase (vegeu [EstatCicle.fase]) i el temps des del
/// principi, en dècimes de segon.
typedef Posicio = ({int fase, int temps});

/// On és el cicle [passades] dècimes després que l'EVO contestés [c]. [durades]
/// són les de [SessioEvo.durades].
Posicio avanca(EstatCicle c, List<int> durades, int passades) {
  if (c.fase < 1 || c.fase > durades.length) {
    return (fase: c.fase, temps: c.tempsCicle);
  }
  var f = c.fase - 1;
  var t = c.tempsFase + (c.marxa == MarxaCicle.engegat ? passades : 0);
  while (t >= durades[f]) {
    // En pausa no passa de fase, encara que s'hagi escurçat.
    if (c.marxa != MarxaCicle.engegat) {
      t = durades[f];
      break;
    }
    t -= durades[f];
    if (++f < durades.length) continue;
    // Amb el polsador, una volta i prou.
    if (c.desat == QueHaDeFer.polsador) {
      return (fase: durades.length, temps: durades.fold(0, (a, b) => a + b));
    }
    f = 0;
  }
  return (fase: f + 1, temps: durades.take(f).fold(0, (a, b) => a + b) + t);
}

/// Dècimes de segon: «1:35».
String rellotge(int decimes) {
  final s = decimes ~/ 10;
  return '${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}';
}

/// Mentre és a la pantalla, pregunta a l'EVO cada segon què fa.
class VigilaCicle extends ConsumerStatefulWidget {
  const VigilaCicle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<VigilaCicle> createState() => _VigilaCicleState();
}

class _VigilaCicleState extends ConsumerState<VigilaCicle> {
  late final Timer _rellotge;
  bool _preguntant = false;

  @override
  void initState() {
    super.initState();
    _rellotge = Timer.periodic(const Duration(seconds: 1), (_) => _pregunta());
    WidgetsBinding.instance.addPostFrameCallback((_) => _pregunta());
  }

  Future<void> _pregunta() async {
    // Amb el mòbil a la butxaca no cal.
    final app = WidgetsBinding.instance.lifecycleState;
    if (_preguntant ||
        !mounted ||
        (app != null && app != AppLifecycleState.resumed) ||
        !ref.read(sessioEvoProvider).potCanviar ||
        !ref.read(sessioEvoProvider).estat.teCicle) {
      return;
    }
    _preguntant = true;
    try {
      await ref.read(sessioEvoProvider.notifier).llegeixCicle();
    } on ErrorComunicacio {
      // Un tall ja ocupa la pantalla, i si no, es torna a preguntar.
    } finally {
      _preguntant = false;
    }
  }

  @override
  void dispose() {
    _rellotge.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Fa avançar el temps entre una resposta de l'EVO i la següent.
class AmbTemps extends StatefulWidget {
  const AmbTemps({
    super.key,
    required this.cicle,
    required this.durades,
    required this.builder,
  });

  final EstatCicle cicle;
  final List<int> durades;
  final Widget Function(BuildContext, ValueListenable<Posicio>) builder;

  @override
  State<AmbTemps> createState() => _AmbTempsState();
}

class _AmbTempsState extends State<AmbTemps>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_posa);
  late final ValueNotifier<Posicio> _posicio = ValueNotifier(_a(0));

  Posicio _a(int decimes) => avanca(widget.cicle, widget.durades, decimes);

  void _posa(Duration passat) =>
      _posicio.value = _a(passat.inMilliseconds ~/ 100);

  void _engega() {
    _ticker.stop();
    if (widget.cicle.marxa == MarxaCicle.engegat) _ticker.start();
  }

  @override
  void initState() {
    super.initState();
    _engega();
  }

  @override
  void didUpdateWidget(AmbTemps vell) {
    super.didUpdateWidget(vell);
    if (identical(vell.cicle, widget.cicle)) return;
    _engega();
    // Avisar ara tornaria a pintar qui s'està pintant.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _posicio.value = _a(0);
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _posicio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _posicio);
}
