import 'package:flutter/material.dart';

import '../comunicacio/errors.dart';
import '../dades/model.dart';
import 'colors.dart';
import 'estils.dart';
import 'mides.dart';
import 'nom_bytes.dart';
import 'textos.dart';

/// Un avís curt a sota de la pantalla. El nou treu el que hi hagués.
void avisa(BuildContext context, String text) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
      ),
    );
}

/// Fa una feina amb l'EVO. Si falla, diu per què i torna false. [estat] és el
/// d'abans de la feina, per dir noms i no números.
Future<bool> intenta(
  BuildContext context,
  EstatEvo estat,
  Future<void> Function() feina,
) async {
  try {
    await feina();
    return true;
  } on ErrorComunicacio catch (e) {
    // Un tall ja ocupa tota la pantalla.
    if (e is! ConnexioTallada && context.mounted) {
      avisa(context, e.missatge(estat));
    }
    return false;
  }
}

class Targeta extends StatelessWidget {
  const Targeta({
    super.key,
    required this.child,
    this.triada = false,
    this.onTap,
    this.marge = const EdgeInsets.all(14),
  });

  final Widget child;
  final bool triada;
  final VoidCallback? onTap;
  final EdgeInsets marge;

  @override
  Widget build(BuildContext context) => Material(
    color: triada ? ColorsV3.moratFons : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MidesV3.radiTargeta),
      side: BorderSide(color: triada ? ColorsV3.morat : ColorsV3.vora),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: marge, child: child),
    ),
  );
}

/// Una casella amb el seu botó a la dreta. Si no hi caben, amb la lletra gran o
/// en una pantalla estreta, el botó passa a sota.
class CampIBoto extends StatelessWidget {
  const CampIBoto({
    super.key,
    required this.camp,
    required this.text,
    required this.boto,
  });

  final Widget camp;

  /// El text del botó, per saber quant ocupa.
  final String text;
  final Widget boto;

  static const _separacio = 8.0;

  @override
  Widget build(BuildContext context) {
    final lletra = MediaQuery.textScalerOf(context);
    final mesura = TextPainter(
      text: TextSpan(
        text: text,
        style: Theme.of(
          context,
        ).outlinedButtonTheme.style?.textStyle?.resolve(const {}),
      ),
      textScaler: lletra,
      textDirection: Directionality.of(context),
    )..layout();
    final ocupa = mesura.width + 2 * MidesV3.margeBotoTargeta + _separacio;
    mesura.dispose();
    // Unes tretze lletres i la icona del final.
    final minimCamp = lletra.scale(130) + 60;
    return LayoutBuilder(
      builder: (context, mida) {
        final queda = (mida.maxWidth - ocupa).floorToDouble();
        return Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: _separacio,
          runSpacing: 6,
          children: [
            SizedBox(
              width: queda >= minimCamp ? queda : mida.maxWidth,
              child: camp,
            ),
            boto,
          ],
        );
      },
    );
  }
}

/// Títol amb el botó per tornar enrere a sobre.
class BotoEnrere extends StatelessWidget {
  const BotoEnrere(this.text, {super.key, required this.onPressed});

  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.chevron_left, size: 26),
      label: Text(text),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.only(right: 12),
        alignment: Alignment.centerLeft,
      ),
    ),
  );
}

/// Opcions de costat, una de triada o cap.
class Opcions extends StatelessWidget {
  const Opcions({
    super.key,
    required this.opcions,
    required this.triada,
    required this.onTria,
  });

  final List<String> opcions;
  final int? triada;
  final void Function(int) onTria;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: ColorsV3.moratFons,
      borderRadius: BorderRadius.circular(MidesV3.radiBoto),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          for (final (i, text) in opcions.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == triada,
                child: Material(
                  color: i == triada ? ColorsV3.morat : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: i == triada ? null : () => onTria(i),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: MidesV3.boto,
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Text(
                            text,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: i == triada
                                  ? Colors.white
                                  : ColorsV3.moratFosc,
                            ),
                          ),
                        ),
                      ),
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

/// Un nom que ja és a l'EVO. Es desa en acabar d'escriure'l, sense cap botó.
/// Buit no es desa, si no és que [potSerBuit]: torna el que hi havia.
class CampNom extends StatefulWidget {
  const CampNom({
    super.key,
    required this.valor,
    required this.maxBytes,
    required this.etiqueta,
    required this.desa,
    this.potSerBuit = false,
    this.linies = 1,
  });

  final String valor;
  final int maxBytes;

  /// Per als lectors de pantalla.
  final String etiqueta;

  /// No ha de fallar mai: els errors, els ha d'ensenyar qui la fa.
  final Future<void> Function(String nom) desa;
  final bool potSerBuit;

  /// Fins a quantes línies pot ocupar.
  final int linies;

  @override
  State<CampNom> createState() => _CampNomState();
}

class _CampNomState extends State<CampNom> {
  late final _text = TextEditingController(text: widget.valor);
  final _focus = FocusNode();
  bool _desant = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _desa();
    });
  }

  @override
  void didUpdateWidget(CampNom vell) {
    super.didUpdateWidget(vell);
    if (!_focus.hasFocus && !_desant) _text.text = widget.valor;
  }

  String get _nou => tallaNom(_text.text, widget.maxBytes).trim();

  bool get _haCanviat =>
      _nou != widget.valor && (widget.potSerBuit || _nou.isNotEmpty);

  Future<void> _desa() async {
    if (_desant) return;
    if (_haCanviat) {
      _desant = true;
      await widget.desa(_nou);
      _desant = false;
    }
    if (mounted && !_focus.hasFocus) _text.text = widget.valor;
  }

  @override
  void dispose() {
    // Si se surt de la pantalla sense haver tancat el teclat, també es desa.
    if (!_desant && _haCanviat) widget.desa(_nou);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.etiqueta,
    child: TextField(
      controller: _text,
      focusNode: _focus,
      minLines: 1,
      maxLines: widget.linies,
      style: EstilsV3.camp,
      // El llapis diu que el nom es pot canviar; tocar-lo obre el teclat.
      decoration: const InputDecoration(
        suffixIcon: Padding(
          padding: EdgeInsets.only(left: 2, right: 8),
          child: Icon(Icons.edit_outlined, size: 18, color: ColorsV3.morat),
        ),
        suffixIconConstraints: BoxConstraints(),
      ),
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      inputFormatters: [LimitBytes(widget.maxBytes)],
      onTapOutside: (_) => _focus.unfocus(),
    ),
  );
}

/// Demana un o més noms abans de fer res. Torna null si es cancel·la.
Future<List<String>?> demanaNoms(
  BuildContext context, {
  required String titol,
  required String explicacio,
  required String accio,
  required List<({String etiqueta, String proposta})> noms,
  required int maxBytes,
  String? avis,
}) => showDialog<List<String>>(
  context: context,
  builder: (_) => _DialegNoms(titol, explicacio, accio, noms, maxBytes, avis),
);

class _DialegNoms extends StatefulWidget {
  const _DialegNoms(
    this.titol,
    this.explicacio,
    this.accio,
    this.noms,
    this.maxBytes,
    this.avis,
  );

  final String titol, explicacio, accio;
  final List<({String etiqueta, String proposta})> noms;
  final int maxBytes;
  final String? avis;

  @override
  State<_DialegNoms> createState() => _DialegNomsState();
}

class _DialegNomsState extends State<_DialegNoms> {
  late final _textos = [
    for (final n in widget.noms) TextEditingController(text: n.proposta),
  ];

  @override
  void dispose() {
    for (final t in _textos) {
      t.dispose();
    }
    super.dispose();
  }

  void _acaba() => Navigator.pop(context, [
    for (final (i, t) in _textos.indexed)
      switch (tallaNom(t.text, widget.maxBytes).trim()) {
        '' => widget.noms[i].proposta,
        final nom => nom,
      },
  ]);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titol),
    scrollable: true,
    constraints: MidesV3.dialeg,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        if (widget.avis case final avis?)
          Text(avis, style: const TextStyle(color: ColorsV3.mal)),
        Text(widget.explicacio),
        for (final (i, n) in widget.noms.indexed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Text(n.etiqueta, style: EstilsV3.petit),
              TextField(
                controller: _textos[i],
                style: EstilsV3.camp,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: i + 1 < _textos.length
                    ? TextInputAction.next
                    : TextInputAction.done,
                inputFormatters: [LimitBytes(widget.maxBytes)],
                onTap: () => _textos[i].selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: _textos[i].text.length,
                ),
              ),
            ],
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(TextosV3.cancella),
      ),
      FilledButton(onPressed: _acaba, child: Text(widget.accio)),
    ],
  );
}

Future<bool> confirma(
  BuildContext context, {
  required String titol,
  String? detall,
  required String accio,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titol),
        scrollable: true,
        constraints: MidesV3.dialeg,
        content: detall == null ? null : Text(detall),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(TextosV3.cancella),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(accio),
          ),
        ],
      ),
    ) ??
    false;
