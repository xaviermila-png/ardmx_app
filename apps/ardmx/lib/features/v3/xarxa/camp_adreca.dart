import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/textos.dart';
import '../dades/cataleg.dart';
import '../dades/model.dart';
import '../dades/xarxa.dart';
import 'interruptors_dip.dart';

/// Si un aparell de [canals] canals hi cap, i el text que ho explica.
/// [excepte] és el dispositiu que s'està movent.
({bool be, String text}) estudiaAdreca(
  EstatEvo estat,
  int? adreca,
  int canals, {
  int? excepte,
}) {
  final maxim = ultimaAdreca(canals);
  if (adreca == null || adreca < 1 || adreca > maxim) {
    return (be: false, text: TextosV3.adrecaRang(maxim));
  }
  if (excepte != null && estat.dispositiu(excepte)?.adreca == adreca) {
    return (be: true, text: TextosV3.adrecaActual);
  }
  final d = estat.trepitjat(adreca, canals, excepte: excepte);
  return d == null
      ? (be: true, text: TextosV3.adrecaLliure(adreca, adreca + canals - 1))
      : (
          be: false,
          text: TextosV3.adrecaTrepitja(d.nomVisible, d.adreca, d.ultimCanal),
        );
}

/// L'adreça amb botons de més i menys, i a sota si és lliure o de qui és.
class CampAdreca extends StatefulWidget {
  const CampAdreca({
    super.key,
    required this.estat,
    required this.canals,
    required this.valor,
    required this.onCanvi,
    this.excepte,
    this.ambDip = false,
  });

  final EstatEvo estat;
  final int canals;

  /// null: el que hi ha escrit no és un número.
  final int? valor;
  final void Function(int? adreca) onCanvi;
  final int? excepte;

  /// Dibuixa com han d'estar els interruptors de l'aparell.
  final bool ambDip;

  @override
  State<CampAdreca> createState() => _CampAdrecaState();
}

class _CampAdrecaState extends State<CampAdreca> {
  late final _text = TextEditingController(text: '${widget.valor ?? ''}');

  @override
  void didUpdateWidget(CampAdreca vell) {
    super.didUpdateWidget(vell);
    if (widget.valor != int.tryParse(_text.text)) {
      _text.text = '${widget.valor ?? ''}';
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _mou(int pas) => widget.onCanvi(
    ((widget.valor ?? 0) + pas).clamp(1, ultimaAdreca(widget.canals)),
  );

  @override
  Widget build(BuildContext context) {
    final e = estudiaAdreca(
      widget.estat,
      widget.valor,
      widget.canals,
      excepte: widget.excepte,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        const Text(TextosV3.adreca, style: EstilsV3.etiqueta),
        Row(
          spacing: 10,
          children: [
            _boto(Icons.remove, TextosV3.menys, -1),
            Expanded(
              child: Semantics(
                label: TextosV3.adreca,
                child: TextField(
                  controller: _text,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  onChanged: (t) => widget.onCanvi(int.tryParse(t)),
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                ),
              ),
            ),
            _boto(Icons.add, TextosV3.mes, 1),
          ],
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            e.text,
            style: EstilsV3.text.copyWith(
              color: e.text == TextosV3.adrecaActual
                  ? ColorsV3.textFluix
                  : e.be
                  ? ColorsV3.be
                  : ColorsV3.mal,
            ),
          ),
        ),
        // Amb una adreça que no pot ser, no s'ha de tocar res a l'aparell.
        if (widget.ambDip && e.be) InterruptorsDip(widget.valor!),
      ],
    );
  }

  Widget _boto(IconData icona, String text, int pas) => IconButton.outlined(
    onPressed: () => _mou(pas),
    tooltip: text,
    icon: Icon(icona, size: 28),
    style: IconButton.styleFrom(
      minimumSize: const Size.square(60),
      backgroundColor: Colors.white,
      foregroundColor: ColorsV3.morat,
      side: const BorderSide(color: ColorsV3.morat),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MidesV3.radiBoto),
      ),
    ),
  );
}
