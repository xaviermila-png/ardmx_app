import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import '../escenes/llum.dart';

/// De segon en segon; per sota d'un segon, de dècima en dècima.
int duradaMenys(int d) => d > 20
    ? d - 10
    : d > 10
    ? 10
    : d > 1
    ? d - 1
    : 1;
int duradaMes(int d) => d < 10 ? d + 1 : d + 10;

/// La durada escrita en minuts i segons, en dècimes. null si no és bona.
int? llegeixDurada(String minuts, String segons) {
  final m = minuts.trim().isEmpty ? 0 : int.tryParse(minuts.trim());
  final s = RegExp(r'^(\d{0,5})(?:[.,](\d?))?$').firstMatch(segons.trim());
  if (m == null || m < 0 || s == null) return null;
  int de(String? t) => t == null || t.isEmpty ? 0 : int.parse(t);
  final d = (m * 60 + de(s[1])) * 10 + de(s[2]);
  return d < 1 || d > maxCicle ? null : d;
}

/// Les durades de les escenes i de les transicions.
class QuantDura extends ConsumerWidget {
  const QuantDura({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(sessioEvoProvider.select((s) => (s.estat, s.escenesPendents)));
    final sessio = ref.read(sessioEvoProvider);
    final n = sessio.estat.nombreEscenes;
    if (sessio.durades.isEmpty) {
      return const Text(TextosV3.llegintEscena, style: EstilsV3.textFluix);
    }
    // Sobre l'últim valor, no el que hi ha pintat: es pot tocar molt de pressa.
    void posa(int escena, EscenaEvo Function(EscenaEvo) canvi) {
      final ara = ref.read(sessioEvoProvider).escenaEvo(escena);
      if (ara == null) return;
      intenta(
        context,
        sessio.estat,
        () => ref.read(sessioEvoProvider.notifier).posaDurades(canvi(ara)),
      );
    }

    return Targeta(
      marge: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var s = 1; s <= n; s++)
            if (sessio.escenaEvo(s) case final e?) ...[
              _Fila(
                key: ValueKey('escena $s'),
                numero: s,
                nom: e.nomVisible,
                durada: e.durada,
                onCanvi: (f) =>
                    posa(s, (e) => e.ambDurades(durada: f(e.durada))),
              ),
              _Fila(
                key: ValueKey('transicio $s'),
                nom: TextosV3.transicioA(sessio.nomEscena(s % n + 1)),
                durada: e.transicio,
                onCanvi: (f) =>
                    posa(s, (e) => e.ambDurades(transicio: f(e.transicio))),
              ),
            ],
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({
    super.key,
    this.numero,
    required this.nom,
    required this.durada,
    required this.onCanvi,
  });

  /// null si és una transició.
  final int? numero;
  final String nom;
  final int durada;
  final void Function(int Function(int ara)) onCanvi;

  Future<void> _escriu(BuildContext context) async {
    final nova = await showDialog<int>(
      context: context,
      builder: (_) => _DialegDurada(nom, durada),
    );
    if (nova != null && nova != durada && context.mounted) {
      onCanvi((_) => nova);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esEscena = numero != null;
    final titol = Row(
      spacing: 10,
      children: [
        SizedBox(
          width: 28,
          child: esEscena
              ? Container(
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ColorsV3.morat,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$numero',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                )
              : const Icon(
                  Icons.arrow_downward,
                  size: 22,
                  color: ColorsV3.morat,
                ),
        ),
        Expanded(
          child: Text(
            nom,
            style: esEscena
                ? EstilsV3.nom
                : const TextStyle(fontSize: 14, color: Color(0xFF4A4458)),
          ),
        ),
      ],
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _boto(
          Icons.remove,
          TextosV3.menysDurada(nom),
          durada > 1 ? () => onCanvi(duradaMenys) : null,
        ),
        SizedBox(
          width: 72,
          child: Semantics(
            button: true,
            label: TextosV3.escriuDurada(nom),
            child: InkWell(
              onTap: () => _escriu(context),
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: MidesV3.boto,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        textDuradaCurta(durada),
                        style: EstilsV3.camp.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationStyle: TextDecorationStyle.dotted,
                          decorationColor: ColorsV3.voraCamp,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        _boto(
          Icons.add,
          TextosV3.mesDurada(nom),
          durada < maxCicle ? () => onCanvi(duradaMes) : null,
        ),
      ],
    );
    return ColoredBox(
      color: esEscena ? Colors.white : const Color(0xFFF7F4FD),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
        child: LayoutBuilder(
          // Amb la lletra gran, els botons van a sota del nom.
          builder: (context, mida) =>
              mida.maxWidth < MediaQuery.textScalerOf(context).scale(280)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [titol, controls],
                )
              : Row(
                  children: [
                    Expanded(child: titol),
                    controls,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _boto(IconData icona, String text, VoidCallback? onPressed) =>
      IconButton.outlined(
        tooltip: text,
        onPressed: onPressed,
        icon: Icon(icona, size: 20),
        style: IconButton.styleFrom(
          fixedSize: const Size.square(44),
          backgroundColor: Colors.white,
          foregroundColor: ColorsV3.morat,
          side: const BorderSide(color: ColorsV3.voraCamp),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
}

class _DialegDurada extends StatefulWidget {
  const _DialegDurada(this.nom, this.durada);

  final String nom;
  final int durada;

  @override
  State<_DialegDurada> createState() => _DialegDuradaState();
}

class _DialegDuradaState extends State<_DialegDurada> {
  late final _minuts = TextEditingController(text: '${widget.durada ~/ 600}');
  late final _segons = TextEditingController(
    text: () {
      final d = widget.durada % 600;
      return d % 10 == 0 ? '${d ~/ 10}' : '${d ~/ 10},${d % 10}';
    }(),
  );

  int? get _durada => llegeixDurada(_minuts.text, _segons.text);

  @override
  void dispose() {
    _minuts.dispose();
    _segons.dispose();
    super.dispose();
  }

  void _acaba() {
    if (_durada case final d?) Navigator.pop(context, d);
  }

  Widget _camp(String etiqueta, TextEditingController text, bool ultim) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            Text(etiqueta, style: EstilsV3.petit),
            TextField(
              controller: text,
              autofocus: ultim,
              style: EstilsV3.camp,
              keyboardType: TextInputType.numberWithOptions(decimal: ultim),
              textInputAction: ultim
                  ? TextInputAction.done
                  : TextInputAction.next,
              onTap: () => text.selection = TextSelection(
                baseOffset: 0,
                extentOffset: text.text.length,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: ultim ? (_) => _acaba() : null,
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(TextosV3.quantDuraAixo(widget.nom)),
    scrollable: true,
    constraints: MidesV3.dialeg,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 12,
          children: [
            _camp(TextosV3.minuts, _minuts, false),
            _camp(TextosV3.segons, _segons, true),
          ],
        ),
        Text(
          TextosV3.duradaRang,
          style: EstilsV3.petit.copyWith(
            color: _durada == null ? ColorsV3.mal : null,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(TextosV3.cancella),
      ),
      FilledButton(
        onPressed: _durada == null ? null : _acaba,
        child: const Text(TextosV3.canvia),
      ),
    ],
  );
}
