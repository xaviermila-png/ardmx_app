import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bluetooth/bluetooth_connection_state.dart';
import '../../core/bluetooth/device_identification_service.dart';
import '../../routing/app_router.dart';
import '../../state/providers.dart';
import '../../widgets/pin_dialog.dart';
import 'cicle/pagina_cicle.dart';
import 'comu/colors.dart';
import 'comu/estils.dart';
import 'comu/mides.dart';
import 'comu/peces.dart';
import 'comu/textos.dart';
import 'dades/model.dart';
import 'dades/sessio.dart';
import 'escenes/cicle_aturat.dart';
import 'escenes/pagina_escenes.dart';
import 'pessebre/pagina_pessebre.dart';
import 'xarxa/pagina_xarxa.dart';
import 'xarxa/vista.dart';

/// En l'ordre del menú. S'obre pel Pessebre.
enum Seccio {
  pessebre(TextosV3.pessebre, Icons.home_outlined),
  xarxa(TextosV3.xarxa, Icons.lan_outlined),
  escenes(TextosV3.escenes, Icons.filter_none),
  cicle(TextosV3.cicle, Icons.replay);

  const Seccio(this.nom, this.icona);

  final String nom;
  final IconData icona;
}

/// Les pantalles v3: el menú, la connexió i, a dins, la secció triada.
class PaginaV3 extends ConsumerStatefulWidget {
  const PaginaV3({super.key});

  @override
  ConsumerState<PaginaV3> createState() => _PaginaV3State();
}

class _PaginaV3State extends ConsumerState<PaginaV3> {
  Seccio _seccio = Seccio.pessebre;

  /// On era abans d'entrar a Escenes, per si es cancel·la.
  Seccio _anterior = Seccio.pessebre;
  bool _connectant = false;
  String? _avis;
  bool _sortint = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _llegeix());
  }

  Future<void> _llegeix() => ref.read(sessioEvoProvider.notifier).llegeixTot();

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
    _sortint = true;
    final servei = ref.read(bluetoothConnectionServiceProvider.notifier);
    unawaited(Navigator.of(context).pushReplacementNamed(AppRoutes.splash));
    await servei.disconnect();
  }

  /// Des del menú: si s'ha aturat el cicle, ho recorda abans.
  Future<void> _desconnecta() async {
    if (!await surtDEscenes(context, ref, desconnecta: true)) return;
    if (!mounted) return;
    await ref.read(sessioEvoProvider.notifier).acabaCanvis();
    if (mounted) await _surt();
  }

  Future<void> _enrere() async {
    final sessio = ref.read(sessioEvoProvider);
    if (sessio.feina != null) return;
    if (sessio.fase == FaseSessio.aPunt) {
      if (_seccio == Seccio.xarxa) {
        final vista = ref.read(vistaXarxaProvider.notifier);
        if (ref.read(vistaXarxaProvider) is VistaElement &&
            !await surtDEscenes(context, ref)) {
          return;
        }
        if (!mounted || vista.enrere()) return;
      } else if (_seccio == Seccio.escenes &&
          !llistaIDetallJunts(MediaQuery.sizeOf(context)) &&
          ref.read(elementObertProvider) != null) {
        ref.read(elementObertProvider.notifier).obre(null);
        return;
      }
      if (_seccio != Seccio.pessebre) {
        await _triaSeccio(Seccio.pessebre);
        return;
      }
      // Si s'ha de parlar del cicle, aquella pregunta ja permet quedar-se.
      if (quedaConfigurant(ref)) {
        await _desconnecta();
        return;
      }
      if (!await confirma(
        context,
        titol: TextosV3.voldriesDesconnectar,
        accio: TextosV3.desconnecta,
      )) {
        return;
      }
    }
    if (mounted) await _surt();
  }

  @override
  Widget build(BuildContext context) {
    // Un tall tanca els diàlegs oberts: el que s'hi preguntava ja no val.
    ref.listen(sessioEvoProvider.select((s) => s.fase), (_, fase) {
      if (fase == FaseSessio.tallada && !_sortint) {
        final pagina = ModalRoute.of(context);
        Navigator.of(context).popUntil((r) => r == pagina);
      }
    });
    final sessio = ref.watch(sessioEvoProvider);
    final vista = ref.watch(vistaXarxaProvider);
    // S'ha de recordar encara que es canviï de secció o es talli la connexió.
    ref.watch(cicleAturatProvider);
    ref.watch(elementObertProvider);
    final aPunt = sessio.fase == FaseSessio.aPunt;
    final junts = llistaIDetallJunts(MediaQuery.sizeOf(context));
    final cos = SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: AbsorbPointer(
              absorbing: sessio.feina != null,
              child: aPunt ? _contingut(sessio, junts) : _espera(sessio),
            ),
          ),
          if (sessio.feina case final feina?)
            Positioned(left: 0, right: 0, top: 0, child: _feina(feina)),
        ],
      ),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (haSortit, _) {
        if (!haSortit) _enrere();
      },
      child: Scaffold(
        body: aPunt && junts
            ? Row(
                children: [
                  SafeArea(
                    right: false,
                    child: AbsorbPointer(
                      absorbing: sessio.feina != null,
                      child: NavigationRail(
                        minWidth: 96,
                        labelType: NavigationRailLabelType.all,
                        selectedIndex: _seccio.index,
                        onDestinationSelected: (i) =>
                            _triaSeccio(Seccio.values[i]),
                        destinations: [
                          for (final s in Seccio.values)
                            NavigationRailDestination(
                              icon: Icon(s.icona),
                              label: Text(s.nom),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1, color: Color(0xFFE5E7EB)),
                  Expanded(child: cos),
                ],
              )
            : cos,
        bottomNavigationBar:
            aPunt && !junts && (_seccio != Seccio.xarxa || vista is VistaLlista)
            ? AbsorbPointer(
                absorbing: sessio.feina != null,
                child: NavigationBar(
                  selectedIndex: _seccio.index,
                  onDestinationSelected: (i) => _triaSeccio(Seccio.values[i]),
                  destinations: [
                    for (final s in Seccio.values)
                      NavigationDestination(icon: Icon(s.icona), label: s.nom),
                  ],
                ),
              )
            : null,
      ),
    );
  }

  Future<void> _triaSeccio(Seccio nova) async {
    if (nova == _seccio) return;
    final alControl =
        _seccio == Seccio.xarxa && ref.read(vistaXarxaProvider) is VistaElement;
    if (nova != Seccio.escenes &&
        (_seccio == Seccio.escenes || alControl) &&
        !await surtDEscenes(context, ref)) {
      return;
    }
    if (!mounted) return;
    if (alControl) ref.read(vistaXarxaProvider.notifier).enrere();
    ref.read(elementObertProvider.notifier).obre(null);
    setState(() {
      _anterior = _seccio;
      _seccio = nova;
    });
  }

  Widget _feina(String text) => Material(
    color: ColorsV3.moratFons,
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Text(text, style: EstilsV3.etiqueta),
          ),
        ],
      ),
    ),
  );

  Widget _contingut(SessioEvo sessio, bool junts) {
    final capcalera = Row(
      children: [
        Expanded(
          // Al Pessebre, el nom ja és el títol.
          child: Text(
            _seccio == Seccio.pessebre
                ? ''
                : sessio.estat.pessebre.isEmpty
                ? TextosV3.sensePessebre
                : sessio.estat.pessebre,
            style: EstilsV3.etiqueta.copyWith(color: ColorsV3.textFluix),
          ),
        ),
        // Amb lletra molt gran, val més partir la línia que sortir-ne.
        Flexible(
          child: PopupMenuButton<void>(
            tooltip: '',
            itemBuilder: (_) => [
              PopupMenuItem(
                onTap: _llegeix,
                child: const Text(TextosV3.tornaALlegir),
              ),
              PopupMenuItem(
                onTap: _desconnecta,
                child: const Text(TextosV3.desconnecta),
              ),
            ],
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: MidesV3.boto),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 7,
                children: [
                  Icon(Icons.circle, size: 9, color: ColorsV3.be),
                  Flexible(
                    child: Text(
                      TextosV3.connectat,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: ColorsV3.be,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_drop_down, size: 20, color: ColorsV3.be),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    return switch (_seccio) {
      Seccio.pessebre => PaginaPessebre(junts: junts, capcalera: capcalera),
      Seccio.xarxa => PaginaXarxa(junts: junts, capcalera: capcalera),
      Seccio.escenes => EntradaEscenes(
        key: const Key('escenes'),
        cancella: () => setState(() => _seccio = _anterior),
        child: PaginaEscenes(junts: junts, capcalera: capcalera),
      ),
      Seccio.cicle => PaginaCicle(junts: junts, capcalera: capcalera),
    };
  }

  /// Llegint, sense resposta o sense connexió.
  Widget _espera(SessioEvo sessio) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(24),
        children: [
          ...switch (sessio.fase) {
            FaseSessio.error => [
              Text(
                sessio.error!.missatge(sessio.estat),
                style: EstilsV3.subtitol,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _llegeix,
                child: const Text(TextosV3.tornaAProvar),
              ),
            ],
            FaseSessio.tallada => [
              const Text(TextosV3.tallada, style: EstilsV3.subtitol),
              const SizedBox(height: 12),
              const Text(TextosV3.talladaComprova, style: EstilsV3.text),
              if (ref.read(cicleAturatProvider)?.mode case final mode?
                  when mode != ModeCicle.polsador || sessio.estat.teCicle) ...[
                const SizedBox(height: 12),
                Text(
                  sessio.estat.teCicle && mode != ModeCicle.manual
                      ? TextosV3.quedaConfigurant
                      : TextosV3.cicleQuedaAturat,
                  style: EstilsV3.text,
                ),
              ],
              if (_avis != null) ...[
                const SizedBox(height: 12),
                Text(
                  _avis!,
                  style: EstilsV3.text.copyWith(color: ColorsV3.mal),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _connectant ? null : _tornaAConnectar,
                child: Text(
                  _connectant ? TextosV3.connectant : TextosV3.tornaAConnectar,
                ),
              ),
            ],
            _ => [
              const Text(TextosV3.llegint, style: EstilsV3.subtitol),
              const SizedBox(height: 20),
              LinearProgressIndicator(value: sessio.progres),
            ],
          },
          const SizedBox(height: 12),
          TextButton(onPressed: _surt, child: const Text(TextosV3.desconnecta)),
        ],
      ),
    ),
  );
}
