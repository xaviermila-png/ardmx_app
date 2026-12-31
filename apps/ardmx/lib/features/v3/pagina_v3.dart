import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bluetooth/bluetooth_connection_state.dart';
import '../../core/bluetooth/device_identification_service.dart';
import '../../routing/app_router.dart';
import '../../state/providers.dart';
import '../../widgets/pin_dialog.dart';
import 'cicle/botons_cicle.dart';
import 'cicle/pagina_cicle.dart';
import 'comu/colors.dart';
import 'comu/estils.dart';
import 'comu/mides.dart';
import 'comu/peces.dart';
import 'comu/textos.dart';
import 'comunicacio/connexio_rapida.dart';
import 'configuracio/pagina_configuracio.dart';
import 'configuracio/pagina_eines.dart';
import 'configuracio/pagina_parametres.dart';
import 'dades/model.dart';
import 'dades/sessio.dart';
import 'escenes/pagina_escenes.dart';
import 'menu/menu_principal.dart';
import 'simulador/eines_prova.dart';
import 'xarxa/pagina_xarxa.dart';
import 'xarxa/vista.dart';

/// Les de dins de Configuració van a partir d'[escenes], en l'ordre dels
/// botons.
enum Pantalla {
  menu(TextosV3.menuPrincipal),
  configuracio(TextosV3.configuracio),
  escenes(TextosV3.escenes, Icons.filter_none),
  cicle(TextosV3.cicle, Icons.refresh),
  aparells(TextosV3.aparells, Icons.lan_outlined),
  eines(TextosV3.eines, Icons.build_outlined),
  parametres(TextosV3.parametres, Icons.tune);

  const Pantalla(this.nom, [this.icona]);

  final String nom;
  final IconData? icona;
}

/// Les pantalles v3: la barra de dalt, la connexió i, a dins, la que toqui.
///
/// Mentre s'és a Configuració, l'EVO es queda aturat en una escena (V85). En
/// tornar al Menú Principal fa el que hi ha desat (V88=desat).
class PaginaV3 extends ConsumerStatefulWidget {
  const PaginaV3({super.key});

  @override
  ConsumerState<PaginaV3> createState() => _PaginaV3State();
}

class _PaginaV3State extends ConsumerState<PaginaV3> {
  Pantalla _pantalla = Pantalla.menu;
  bool _connectant = false;
  String? _avis;
  bool _sortint = false;

  /// S'espera l'EVO per entrar o sortir de Configuració.
  bool _passant = false;

  /// L'EVO d'aquesta pàgina. En desconnectar, el servei l'oblida.
  late final _aparell = DiscoveredDevice(
    address: ref.read(bluetoothConnectionServiceProvider).deviceAddress ?? '',
    name: ref.read(bluetoothConnectionServiceProvider).deviceName,
  );

  /// Es veuen els llums de l'EVO de prova, per sobre de tot.
  bool _llums = false;

  @override
  void initState() {
    super.initState();
    _aparell;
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
    final avis = await () async {
      await servei.connect(_aparell);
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

  /// Com a la Store: a la pantalla de connexió, sense desconnectar.
  Future<void> _aConnexio() async {
    await ref.read(sessioEvoProvider.notifier).acabaCanvis();
    if (!mounted) return;
    _sortint = true;
    unawaited(Navigator.of(context).pushReplacementNamed(AppRoutes.splash));
  }

  /// Com a la Store: desconnecta i tanca l'app.
  Future<void> _tanca() async {
    await ref.read(sessioEvoProvider.notifier).acabaCanvis();
    if (!mounted) return;
    _sortint = true;
    await ref.read(bluetoothConnectionServiceProvider.notifier).disconnect();
    await SystemNavigator.pop();
  }

  /// Com s'ha demanat el gràfic del cicle: de costat, dret, o null si mana el
  /// mòbil. Va encara que el gir automàtic estigui desactivat.
  bool? _deCostat;

  void _gira(bool? deCostat) {
    if (_deCostat == deCostat) return;
    _deCostat = deCostat;
    unawaited(
      SystemChrome.setPreferredOrientations(switch (deCostat) {
        true => const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
        false => const [DeviceOrientation.portraitUp],
        null => const [],
      }),
    );
  }

  @override
  void dispose() {
    _gira(null);
    super.dispose();
  }

  void _obre(Pantalla p) {
    _gira(null);
    ref.read(vistaXarxaProvider.notifier).obre(const VistaLlista());
    ref.read(elementObertProvider.notifier).obre(null);
    setState(() => _pantalla = p);
  }

  /// Fa [ordre] i, si va bé, obre [p].
  Future<void> _passa(
    Pantalla p,
    Future<void> Function(ControlSessio) ordre,
  ) async {
    if (_passant) return;
    setState(() => _passant = true);
    final fet = await intenta(
      context,
      ref.read(sessioEvoProvider).estat,
      () => ordre(ref.read(sessioEvoProvider.notifier)),
    );
    if (!mounted) return;
    setState(() => _passant = false);
    // Si mentrestant s'ha tallat, ja es decidirà en tornar a llegir.
    if (fet && ref.read(sessioEvoProvider).fase == FaseSessio.aPunt) _obre(p);
  }

  Future<void> _enrere() async {
    if (_llums) {
      setState(() => _llums = false);
      return;
    }
    final sessio = ref.read(sessioEvoProvider);
    if (sessio.feina != null || _passant || _sortint) return;
    if (sessio.fase != FaseSessio.aPunt) {
      await _surt();
      return;
    }
    switch (_pantalla) {
      case Pantalla.menu:
        await _aConnexio();
      case Pantalla.configuracio:
        await _passa(Pantalla.menu, (c) => c.fesElDesat());
      // Si s'ha girat amb el botó, primer es torna a posar dreta.
      case Pantalla.cicle
          when _deCostat == true && mobilGirat(MediaQuery.sizeOf(context)):
        _gira(false);
      case Pantalla.cicle when sessio.cicle.configurant == 0:
        await _passa(Pantalla.configuracio, (c) => c.tornaAConfigurar());
      case Pantalla.aparells
          when ref.read(vistaXarxaProvider.notifier).enrere():
        break;
      case Pantalla.escenes
          when !llistaIDetallJunts(MediaQuery.sizeOf(context)) &&
              ref.read(elementObertProvider) != null:
        ref.read(elementObertProvider.notifier).obre(null);
      default:
        _obre(Pantalla.configuracio);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessioEvoProvider.select((s) => s.fase), (_, fase) {
      if (_sortint) return;
      // Un tall tanca els diàlegs oberts: el que s'hi preguntava ja no val.
      if (fase == FaseSessio.tallada) {
        _gira(null);
        final pagina = ModalRoute.of(context);
        Navigator.of(context).popUntil((r) => r == pagina);
      }
      // En llegir l'EVO, mana si encara està configurant o ja no.
      if (fase == FaseSessio.aPunt) {
        final configurant = ref.read(sessioEvoProvider).cicle.configurant > 0;
        if (!configurant && _pantalla != Pantalla.menu) {
          _obre(Pantalla.menu);
        } else if (configurant && _pantalla == Pantalla.menu) {
          _obre(Pantalla.configuracio);
        }
      }
    });
    final sessio = ref.watch(sessioEvoProvider);
    // S'ha de recordar encara que es talli la connexió.
    ref.watch(vistaXarxaProvider);
    ref.watch(elementObertProvider);
    final aPunt = sessio.fase == FaseSessio.aPunt;
    final eines = ref.watch(einesProvaProvider);
    final prova = eines?.aparell.address == _aparell.address ? eines : null;
    final junts = llistaIDetallJunts(MediaQuery.sizeOf(context));
    final nomesGrafic =
        aPunt &&
        !_llums &&
        _pantalla == Pantalla.cicle &&
        PaginaCicle.nomesGrafic(sessio, MediaQuery.sizeOf(context));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (haSortit, _) {
        if (!haSortit) _enrere();
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: nomesGrafic ? MidesV3.barraBaixa : null,
          title: Text(
            _llums
                ? 'Veure els llums'
                : aPunt
                ? _pantalla.nom
                : TextosV3.sensePessebre,
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: TextosV3.enrere,
            onPressed: _enrere,
          ),
          actions: [
            if (aPunt && !_llums && _pantalla == Pantalla.menu)
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: TextosV3.surt,
                onPressed: _tanca,
              ),
            if (nomesGrafic) ...[
              AbsorbPointer(
                absorbing: sessio.feina != null || _passant,
                child: BotonsCicle(sessio.cicle, petits: true),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.stay_current_portrait),
                tooltip: TextosV3.dret,
                onPressed: () => _gira(false),
              ),
            ],
            const _EstatBluetooth(),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              ?prova?.franja(
                onLlums: _llums ? null : () => setState(() => _llums = true),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AbsorbPointer(
                        absorbing: sessio.feina != null || _passant,
                        child: aPunt ? _contingut(junts) : _espera(sessio),
                      ),
                    ),
                    if (sessio.feina case final feina?)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        child: _feina(feina),
                      ),
                    // A sota tot es queda com estava.
                    if (prova != null && _llums)
                      Positioned.fill(
                        child: Material(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          child: prova.llums(),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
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

  Widget _contingut(bool junts) => switch (_pantalla) {
    Pantalla.menu => MenuPrincipal(
      onConfigura: () =>
          _passa(Pantalla.configuracio, (c) => c.comencaAConfigurar()),
    ),
    Pantalla.configuracio => PaginaConfiguracio(
      pantalles: [
        for (final p in Pantalla.values)
          if (p.icona case final icona?)
            (nom: p.nom, icona: icona, obre: () => _obre(p)),
      ],
    ),
    Pantalla.escenes => AmbConnexioRapida(
      key: const Key('escenes'),
      child: PaginaEscenes(junts: junts),
    ),
    Pantalla.cicle => PaginaCicle(junts: junts, onGira: () => _gira(true)),
    Pantalla.aparells => PaginaXarxa(junts: junts),
    Pantalla.eines => const PaginaEines(),
    Pantalla.parametres => const PaginaParametres(),
  };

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
              Text(
                sessio.reiniciant ? TextosV3.reiniciant : TextosV3.tallada,
                style: EstilsV3.subtitol,
              ),
              if (!sessio.reiniciant) ...[
                const SizedBox(height: 12),
                const Text(TextosV3.talladaComprova, style: EstilsV3.text),
                if (sessio.cicle.configurant > 0 &&
                    sessio.cicle.desat != QueHaDeFer.noTriat) ...[
                  const SizedBox(height: 12),
                  const Text(TextosV3.quedaConfigurant, style: EstilsV3.text),
                ],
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

/// L'estat de la connexió a la barra, com a la Store. El nom surt en mantenir-hi
/// el dit.
class _EstatBluetooth extends ConsumerWidget {
  const _EstatBluetooth();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(bluetoothConnectionServiceProvider);
    final (icona, color, text) = switch (c.status) {
      BluetoothConnectionStatus.connected => (
        Icons.bluetooth,
        ColorsV3.be,
        c.deviceName ?? TextosV3.bluetoothConnectat,
      ),
      BluetoothConnectionStatus.connecting => (
        Icons.bluetooth_searching,
        const Color(0xFFB45309),
        TextosV3.connectant,
      ),
      _ => (
        Icons.bluetooth_disabled,
        ColorsV3.textFluix,
        TextosV3.senseConnexio,
      ),
    };
    return Tooltip(
      message: 'Bluetooth: $text',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Icon(icona, color: color, size: 22),
      ),
    );
  }
}
