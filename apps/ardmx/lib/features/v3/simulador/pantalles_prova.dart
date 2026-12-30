import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/bluetooth/bluetooth_connection_service.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import '../escenes/llum.dart';
import '../escenes/peces_escenes.dart';
import 'bluetooth_prova.dart';
import 'eines_prova.dart';
import 'evo_simulat.dart';

class _Textos {
  static const boto = 'EVO de prova, sense aparell';
  static const obre = 'Torna a l’EVO de prova';
  static const franja = 'EVO DE PROVA · no hi ha cap aparell';
  static const veure = 'Veure els llums';
  static const explica =
      'És el que l’EVO de prova treu ara mateix pel DMX. Mirar-ho no canvia '
      'res.';
  static const cap = 'No hi ha cap aparell.';
  static const polsador = 'Prem el polsador';
  static const corrent = 'Treu i torna el corrent';
  static const exemple = 'Torna a l’exemple';
  static const exempleSegur = 'Vols tornar a l’exemple?';
  static const exempleDetall =
      'Es perdran els aparells, les escenes i tot el que hagis canviat a l’EVO '
      'de prova. El teu EVO de debò no es toca.';
  static const exempleFet = 'Ja hi torna a haver l’exemple.';
  static const correntFet =
      'L’EVO de prova s’ha tornat a engegar, i l’app ha perdut la connexió, '
      'com passaria amb un de debò. Per connectar-t’hi, torna enrere.';

  static String premut(Polsador p) => switch (p) {
    Polsador.engega => 'El polsador ha engegat el cicle.',
    Polsador.configurant =>
      'El polsador no fa res mentre configures. Torna al Menú Principal.',
    Polsador.jaVa =>
      'El cicle ja està engegat o en pausa: el polsador no fa '
          'res.',
    Polsador.noManual =>
      'El polsador només engega el cicle en Manual. Tria’l al Menú Principal.',
  };
}

const _taronja = Color(0xFFFFB74D);
const _sobreTaronja = Color(0xFF3E2200);

class EinesProvaApp implements EinesProva {
  const EinesProvaApp();

  @override
  DiscoveredDevice get aparell => BluetoothAmbProva.aparell;

  @override
  Widget boto({required bool obert, required VoidCallback? onPressed}) =>
      SizedBox(
        width: 260,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _taronja,
            foregroundColor: _sobreTaronja,
          ),
          onPressed: onPressed,
          child: Text(
            obert ? _Textos.obre : _Textos.boto,
            textAlign: TextAlign.center,
          ),
        ),
      );

  @override
  Widget franja({VoidCallback? onLlums}) => _Franja(onLlums);

  @override
  Widget llums() => const PaginaLlums();
}

class _Franja extends StatelessWidget {
  const _Franja(this.onLlums);

  final VoidCallback? onLlums;

  @override
  Widget build(BuildContext context) => Material(
    color: _taronja,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: MidesV3.boto),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: MidesV3.marge),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                _Textos.franja,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _sobreTaronja,
                ),
              ),
            ),
            if (onLlums != null)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: _sobreTaronja),
                onPressed: onLlums,
                child: const Text(_Textos.veure),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Els llums de l'EVO de prova, tal com surten del DMX que calcula el simulador.
/// No ha de fer servir mai els càlculs de la pantalla del Cicle: si no
/// coincideixen, s'ha de veure.
class PaginaLlums extends ConsumerStatefulWidget {
  const PaginaLlums({super.key});

  @override
  ConsumerState<PaginaLlums> createState() => _PaginaLlumsState();
}

class _PaginaLlumsState extends ConsumerState<PaginaLlums>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => setState(() {}));

  /// Què ha passat amb l'últim botó. Un avís flotant taparia el polsador.
  String? _avis;

  BluetoothAmbProva get _bluetooth =>
      ref.read(bluetoothConnectionServiceProvider.notifier)
          as BluetoothAmbProva;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Future<void> _corrent() async {
    await _bluetooth.reinicia();
    if (mounted) setState(() => _avis = _Textos.correntFet);
  }

  Future<void> _exemple() async {
    if (!await confirma(
      context,
      titol: _Textos.exempleSegur,
      detall: _Textos.exempleDetall,
      accio: _Textos.exemple,
    )) {
      return;
    }
    if (!mounted) return;
    final sessio = ref.read(sessioEvoProvider.notifier);
    await sessio.acabaCanvis();
    await _bluetooth.tornaALExemple();
    if (!mounted) return;
    if (ref.read(sessioEvoProvider).fase != FaseSessio.tallada) {
      await sessio.llegeixTot();
    }
    if (mounted) setState(() => _avis = _Textos.exempleFet);
  }

  @override
  Widget build(BuildContext context) {
    final evo = _bluetooth.evo!;
    final aparells = evo.aparells;
    final ocupat = ref.watch(
      sessioEvoProvider.select(
        (s) => s.feina != null || s.fase == FaseSessio.llegint,
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: MidesV3.ampladaMaxima),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(MidesV3.marge),
                children: [
                  const Text(_Textos.explica, style: EstilsV3.textFluix),
                  const SizedBox(height: 16),
                  if (aparells.isEmpty)
                    const Text(_Textos.cap, style: EstilsV3.text),
                  for (final d in aparells) ...[
                    Text(d.nom, style: EstilsV3.nom),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 14,
                      children: [
                        for (final e in d.elements) _Llum(e, evo.dmxDe(d, e)),
                      ],
                    ),
                    const SizedBox(height: 22),
                  ],
                  OutlinedButton.icon(
                    onPressed: ocupat ? null : _corrent,
                    icon: const Icon(Icons.power_settings_new),
                    label: const Text(_Textos.corrent),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: ocupat ? null : _exemple,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text(_Textos.exemple),
                  ),
                ],
              ),
            ),
            if (_avis case final avis?)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Semantics(
                  liveRegion: true,
                  child: Text(avis, style: EstilsV3.text),
                ),
              ),
            // Sempre a la vista: s'ha de poder prémer mirant els llums.
            Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton.icon(
                onPressed: () => _avis = _Textos.premut(evo.premPolsador()),
                icon: const Icon(Icons.radio_button_checked),
                label: const Text(_Textos.polsador),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Llum extends StatelessWidget {
  const _Llum(this.element, this.dmx);

  final ElementEvo element;
  final List<int> dmx;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 88,
    child: Column(
      children: [
        SizedBox.square(
          dimension: 60,
          child: MostraColor(
            key: ValueKey(element.id),
            color: colorQueSurt(element, dmx),
            forma: const CircleBorder(),
          ),
        ),
        const SizedBox(height: 4),
        Text(element.nom, textAlign: TextAlign.center, style: EstilsV3.petit),
      ],
    ),
  );
}
