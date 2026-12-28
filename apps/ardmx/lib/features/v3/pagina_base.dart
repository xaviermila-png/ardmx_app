import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bluetooth/bluetooth_connection_state.dart';
import '../../core/bluetooth/device_identification_service.dart';
import '../../routing/app_router.dart';
import '../../state/providers.dart';
import '../../widgets/pin_dialog.dart';
import 'dades/model.dart';
import 'dades/sessio.dart';

/// Provisional (pas 1): ensenya el que s'ha llegit de l'EVO, per comprovar-ho.
/// Les pantalles de debò la substituiran.
class PaginaBase extends ConsumerStatefulWidget {
  const PaginaBase({super.key});

  @override
  ConsumerState<PaginaBase> createState() => _PaginaBaseState();
}

class _PaginaBaseState extends ConsumerState<PaginaBase> {
  bool _connectant = false;
  String? _avis;
  final _rellotge = Stopwatch();
  Duration? _haTrigat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _llegeix());
  }

  Future<void> _llegeix() async {
    _rellotge
      ..reset()
      ..start();
    await ref.read(sessioEvoProvider.notifier).llegeixTot();
    if (mounted) setState(() => _haTrigat = _rellotge.elapsed);
  }

  /// Com a la pantalla d'inici: connecta, identifica i, si cal, demana el PIN.
  Future<void> _tornaAConnectar() async {
    setState(() {
      _connectant = true;
      _avis = null;
    });
    final servei = ref.read(bluetoothConnectionServiceProvider.notifier);
    final abans = ref.read(bluetoothConnectionServiceProvider);
    final avis = await () async {
      await servei.connect(
        DiscoveredDevice(address: abans.deviceAddress!, name: abans.deviceName),
      );
      if (!mounted) return null;
      if (ref.read(bluetoothConnectionServiceProvider).status !=
          BluetoothConnectionStatus.connected) {
        return "No s'ha pogut connectar. Comprova que l'EVO estigui engegat i "
            'a prop.';
      }
      final identifica = ref.read(deviceIdentificationServiceProvider.notifier);
      await identifica.identify();
      if (!mounted) return null;
      if (identifica.evoScreensNeeded != EvoScreens.v3) {
        await servei.disconnect();
        return "L'EVO no ha contestat com s'esperava. Torna-ho a provar.";
      }
      if (identifica.requiresPin &&
          !await promptForPin(context, identifica.verifyPin)) {
        await servei.disconnect();
        return 'Cal el PIN per tornar a connectar.';
      }
      return null;
    }();
    if (!mounted) return;
    setState(() {
      _connectant = false;
      _avis = avis;
    });
    if (avis == null) await _llegeix();
  }

  Future<void> _surt() async {
    final servei = ref.read(bluetoothConnectionServiceProvider.notifier);
    unawaited(Navigator.of(context).pushReplacementNamed(AppRoutes.splash));
    await servei.disconnect();
  }

  @override
  Widget build(BuildContext context) {
    final sessio = ref.watch(sessioEvoProvider);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (haSortit, _) {
        if (!haSortit) _surt();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ARDMX v3'),
          automaticallyImplyLeading: false,
          actions: [
            TextButton(onPressed: _surt, child: const Text('Desconnecta')),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: switch (sessio.fase) {
              FaseSessio.llegint => [
                const Text('Llegint el que hi ha a l’EVO…'),
                const SizedBox(height: 12),
                LinearProgressIndicator(value: sessio.progres),
              ],
              FaseSessio.error => [
                Text(sessio.error!.missatge(sessio.estat)),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _llegeix,
                  child: const Text('Torna-ho a provar'),
                ),
              ],
              FaseSessio.tallada => [
                const Text(
                  'S’ha tallat la connexió amb l’EVO. No es pot canviar res '
                  'fins que torni.',
                ),
                if (_avis != null) Text(_avis!),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _connectant ? null : _tornaAConnectar,
                  child: Text(
                    _connectant ? 'Connectant…' : 'Torna a connectar',
                  ),
                ),
              ],
              FaseSessio.aPunt => _resum(context, sessio.estat),
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _resum(BuildContext context, EstatEvo estat) {
    final titol = Theme.of(context).textTheme.titleMedium;
    String segons(int ds) =>
        '${(ds / 10).toStringAsFixed(1).replaceAll('.', ',')} s';
    return [
      const Text(
        'Pàgina provisional: és el que l’app ha llegit de l’EVO. Encara no es '
        'pot canviar res.',
      ),
      if (_haTrigat != null)
        Text('Lectura: ${segons((_haTrigat!.inMilliseconds / 100).round())}'),
      const SizedBox(height: 12),
      FilledButton(onPressed: _llegeix, child: const Text('Torna a llegir')),
      const SizedBox(height: 16),
      Text(
        estat.pessebre.isEmpty ? 'Pessebre sense nom' : estat.pessebre,
        style: titol,
      ),
      Text('Canals ocupats: ${estat.canalsOcupats} de $maxCanals'),
      Text('Escenes: ${estat.nombreEscenes} de ${estat.maxEscenes}'),
      for (final e in estat.escenes.values)
        Text(
          '${e.numero}. ${e.nomVisible}: ${segons(e.durada)}, '
          'transició ${segons(e.transicio)}',
        ),
      for (final d in estat.dispositius) ...[
        const SizedBox(height: 16),
        Text('${d.nom}, canals ${d.adreca} a ${d.ultimCanal}', style: titol),
        for (final e in d.elements) ...[
          const SizedBox(height: 8),
          Text(
            '${e.nom} (${e.atributs.join(' ')})',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          for (var s = 1; s <= estat.nombreEscenes; s++)
            Text(
              'Escena $s: DMX '
              '${estat.valors[(element: e.id, escena: s)]?.finals(e).join(', ')}'
              ' · ${estat.transicions[(element: e.id, escena: s)]}',
            ),
        ],
      ],
    ];
  }
}
