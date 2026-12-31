import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../comunicacio/errors.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';

typedef _Llegits = ({String descripcio, String nomBluetooth, String pin});

/// El que és de tot l'EVO: noms, cançó, PIN i reset.
class PaginaParametres extends ConsumerStatefulWidget {
  const PaginaParametres({super.key});

  @override
  ConsumerState<PaginaParametres> createState() => _PaginaParametresState();
}

class _PaginaParametresState extends ConsumerState<PaginaParametres> {
  _Llegits? _llegits;
  String? _error;

  ControlSessio get _control => ref.read(sessioEvoProvider.notifier);

  @override
  void initState() {
    super.initState();
    _llegeix();
  }

  Future<void> _llegeix() async {
    try {
      final l = await _control.parametres();
      if (mounted) {
        setState(() {
          _llegits = l;
          _error = null;
        });
      }
    } on ErrorComunicacio catch (e) {
      if (mounted) setState(() => _error = e.missatge());
    }
  }

  Future<bool> _fes(Future<void> Function() feina, [String? fet]) async {
    if (!mounted) return false;
    final be = await intenta(context, ref.read(sessioEvoProvider).estat, feina);
    if (be && fet != null && mounted) avisa(context, fet);
    return be;
  }

  void _posa({String? descripcio, String? pin}) {
    final l = _llegits;
    if (l == null || !mounted) return;
    setState(
      () => _llegits = (
        descripcio: descripcio ?? l.descripcio,
        nomBluetooth: l.nomBluetooth,
        pin: pin ?? l.pin,
      ),
    );
  }

  Future<void> _nomBluetooth(String nom) async {
    if (!await confirma(
      context,
      titol: TextosV3.nomBluetoothSegur,
      detall: TextosV3.nomBluetoothDetall,
      accio: TextosV3.canvia,
    )) {
      return;
    }
    await _fes(() => _control.posaNomBluetooth(nom));
  }

  Future<void> _reset() async {
    if (!await confirma(
      context,
      titol: TextosV3.resetSegur,
      detall: TextosV3.resetDetall,
      accio: TextosV3.resetBoto,
    )) {
      return;
    }
    if (!mounted) return;
    // La pàgina es torna a fer mentre es rellegeix l'EVO.
    final avisos = ScaffoldMessenger.of(context);
    if (await _fes(_control.reset)) {
      avisos.showSnackBar(const SnackBar(content: Text(TextosV3.resetFet)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _llegits;
    if (l == null) {
      return Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 16,
                  children: [
                    Text(_error!, style: EstilsV3.subtitol),
                    FilledButton(
                      onPressed: _llegeix,
                      child: const Text(TextosV3.tornaAProvar),
                    ),
                  ],
                ),
              ),
      );
    }
    final sessio = ref.watch(sessioEvoProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: MidesV3.ampladaMaxima),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MidesV3.marge,
            12,
            MidesV3.marge,
            24,
          ),
          children: [
            for (final x in [
              _Apartat(TextosV3.nomPessebre, [
                CampNom(
                  valor: sessio.estat.pessebre,
                  maxBytes: maxBytesPessebre,
                  etiqueta: TextosV3.nomPessebre,
                  potSerBuit: true,
                  desa: (t) => _fes(() => _control.posaPessebre(t)),
                ),
              ]),
              _Apartat(TextosV3.descripcio, [
                CampNom(
                  valor: l.descripcio,
                  maxBytes: maxBytesDescripcio,
                  etiqueta: TextosV3.descripcio,
                  potSerBuit: true,
                  linies: 4,
                  desa: (t) async {
                    if (await _fes(() => _control.posaDescripcio(t))) {
                      _posa(descripcio: t);
                    }
                  },
                ),
              ]),
              _Apartat(TextosV3.cancoTitol, [
                const Text(TextosV3.cancoExplica, style: EstilsV3.petit),
                Opcions(
                  opcions: [
                    TextosV3.cap,
                    for (var i = 1; i <= maxCanco; i++) '$i',
                  ],
                  triada: sessio.canco,
                  onTria: (i) => _fes(() => _control.posaCanco(i)),
                ),
              ]),
              _NomBluetooth(l.nomBluetooth, onCanvia: _nomBluetooth),
              _Pin(
                l.pin,
                key: ValueKey(l.pin),
                onPosa: (pin) async {
                  if (await _fes(
                    () => _control.posaPin(pin),
                    TextosV3.pinPosat,
                  )) {
                    _posa(pin: pin);
                  }
                },
                onTreu: () async {
                  if (await _fes(_control.treuPin, TextosV3.pinTret)) {
                    _posa(pin: '');
                  }
                },
              ),
              _Apartat(TextosV3.resetTitol, [
                const Text(TextosV3.resetExplica, style: EstilsV3.petit),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    onPressed: _reset,
                    style: EstilsV3.botoTargeta.copyWith(
                      foregroundColor: const WidgetStatePropertyAll(
                        ColorsV3.mal,
                      ),
                      side: const WidgetStatePropertyAll(
                        BorderSide(color: ColorsV3.mal),
                      ),
                    ),
                    child: const Text(TextosV3.resetBoto),
                  ),
                ),
              ]),
            ]) ...[x, const SizedBox(height: 14)],
          ],
        ),
      ),
    );
  }
}

class _Apartat extends StatelessWidget {
  const _Apartat(this.titol, this.fills);

  final String titol;
  final List<Widget> fills;

  @override
  Widget build(BuildContext context) => Targeta(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(titol, style: EstilsV3.nom),
        ...fills,
      ],
    ),
  );
}

/// Amb un botó, i no en acabar d'escriure: l'EVO es reinicia.
class _NomBluetooth extends StatefulWidget {
  const _NomBluetooth(this.nom, {required this.onCanvia});

  final String nom;
  final void Function(String) onCanvia;

  @override
  State<_NomBluetooth> createState() => _NomBluetoothState();
}

class _NomBluetoothState extends State<_NomBluetooth> {
  late final _text = TextEditingController(text: widget.nom);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Apartat(TextosV3.nomBluetooth, [
    const Text(TextosV3.nomBluetoothExplica, style: EstilsV3.petit),
    CampIBoto(
      text: TextosV3.canviaNom,
      camp: TextField(
        key: const Key('nomBluetooth'),
        controller: _text,
        style: EstilsV3.camp,
        autocorrect: false,
        enableSuggestions: false,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9_]')),
          LengthLimitingTextInputFormatter(maxNomBluetooth),
        ],
      ),
      boto: ListenableBuilder(
        listenable: _text,
        builder: (_, _) => OutlinedButton(
          style: EstilsV3.botoTargeta,
          onPressed: _text.text.isEmpty || _text.text == widget.nom
              ? null
              : () => widget.onCanvia(_text.text),
          child: const Text(TextosV3.canviaNom),
        ),
      ),
    ),
  ]);
}

class _Pin extends StatefulWidget {
  const _Pin(this.pin, {super.key, required this.onPosa, required this.onTreu});

  /// Buit si no n'hi ha cap.
  final String pin;
  final void Function(String) onPosa;
  final VoidCallback onTreu;

  @override
  State<_Pin> createState() => _PinState();
}

class _PinState extends State<_Pin> {
  late final _text = TextEditingController(text: widget.pin);
  bool _amagat = true;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final te = widget.pin.isNotEmpty;
    final accio = te ? TextosV3.canviaPin : TextosV3.posaPin;
    return _Apartat(TextosV3.pinTitol, [
      Text(te ? TextosV3.pinAmb : TextosV3.pinSense, style: EstilsV3.petit),
      CampIBoto(
        text: accio,
        camp: TextField(
          key: const Key('pin'),
          controller: _text,
          style: EstilsV3.camp,
          obscureText: _amagat,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          decoration: InputDecoration(
            hintText: TextosV3.pinQuatre,
            suffixIcon: IconButton(
              tooltip: _amagat ? TextosV3.ensenyaPin : TextosV3.amagaPin,
              icon: Icon(_amagat ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _amagat = !_amagat),
            ),
          ),
        ),
        boto: ListenableBuilder(
          listenable: _text,
          builder: (_, _) => OutlinedButton(
            style: EstilsV3.botoTargeta,
            onPressed: _text.text.length != 4 || _text.text == widget.pin
                ? null
                : () => widget.onPosa(_text.text),
            child: Text(accio),
          ),
        ),
      ),
      if (te)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            style: EstilsV3.botoTargeta,
            onPressed: widget.onTreu,
            child: const Text(TextosV3.treuPin),
          ),
        ),
    ]);
  }
}
