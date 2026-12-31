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

/// Obre a sota de tot el menú per canviar quant dura una part del cicle.
/// [part] és la que s'ha triat: 0 l'escena 1, 1 la transició cap a la 2... Torna
/// a ser null quan es tanca. A sobre es continua veient el gràfic, que va
/// canviant.
Future<void> obreQuantDura(
  BuildContext context,
  ValueNotifier<int?> part,
) async {
  await showModalBottomSheet<void>(
    context: context,
    barrierColor: Colors.transparent,
    backgroundColor: Colors.white,
    elevation: 12,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: MidesV3.ampladaMaxima),
    shape: const RoundedRectangleBorder(
      side: BorderSide(color: ColorsV3.vora),
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => _QuantDura(context, part),
  );
  part.value = null;
}

class _QuantDura extends ConsumerWidget {
  const _QuantDura(this.pagina, this.part);

  /// Els avisos han de sortir a la pàgina: a sota del menú no es veurien.
  final BuildContext pagina;
  final ValueNotifier<int?> part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(sessioEvoProvider.select((s) => (s.estat, s.escenesPendents)));
    final sessio = ref.read(sessioEvoProvider);
    return ValueListenableBuilder(
      valueListenable: part,
      builder: (context, i, _) {
        final quantes = sessio.durades.length;
        // Des d'un altre mòbil es poden haver tret escenes.
        if (i == null || i >= quantes) return const SizedBox(height: 1);
        final escena = i ~/ 2 + 1;
        final nom = nomPart(sessio, i);

        // Sobre l'últim valor, no el que hi ha pintat: es pot tocar molt de
        // pressa.
        Future<void> canvia(int Function(int ara) f) async {
          final ara = ref.read(sessioEvoProvider).escenaEvo(escena);
          if (ara == null) return;
          final control = ref.read(sessioEvoProvider.notifier);
          final fet = await intenta(
            pagina,
            sessio.estat,
            () => control.posaDurades(
              i.isEven
                  ? ara.ambDurades(durada: f(ara.durada))
                  : ara.ambDurades(transicio: f(ara.transicio)),
            ),
          );
          if (!fet && context.mounted) {
            if (ModalRoute.of(context)?.isCurrent ?? false) {
              Navigator.pop(context);
            }
          }
        }

        final titol = Row(
          spacing: 10,
          children: [
            _Icona(i.isEven ? escena : null),
            Expanded(child: Text(nom, style: EstilsV3.nom)),
          ],
        );
        final tanca = IconButton(
          tooltip: TextosV3.tanca,
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        );
        Widget passa(IconData icona, String text, int cap) => IconButton(
          tooltip: text,
          onPressed: () => part.value = cap % quantes,
          color: ColorsV3.morat,
          icon: Icon(icona, size: 28),
        );
        final controls = [
          passa(Icons.chevron_left, TextosV3.partAnterior, i - 1),
          _Controls(nom, sessio.durades[i], canvia),
          passa(Icons.chevron_right, TextosV3.partSeguent, i + 1),
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 10),
            child: LayoutBuilder(
              builder: (context, mida) =>
                  mida.maxWidth < MediaQuery.textScalerOf(context).scale(480)
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(child: titol),
                            tanca,
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: controls,
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: titol),
                        ...controls,
                        tanca,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

/// «Dia» o «Transició a Capvespre».
String nomPart(SessioEvo sessio, int part) {
  final escena = part ~/ 2 + 1;
  return part.isEven
      ? sessio.nomEscena(escena)
      : TextosV3.transicioA(
          sessio.nomEscena(escena % sessio.estat.nombreEscenes + 1),
        );
}

class _Icona extends StatelessWidget {
  const _Icona(this.numero);

  /// null si és una transició.
  final int? numero;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 28,
    child: numero == null
        ? const Icon(Icons.arrow_forward, size: 22, color: ColorsV3.morat)
        : Container(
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
          ),
  );
}

/// Menys, la durada, que es pot tocar per escriure-la, i més.
class _Controls extends StatelessWidget {
  const _Controls(this.nom, this.durada, this.onCanvi);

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
    return Row(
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
              key: const Key('escriuDurada'),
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
