import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/bluetooth/bluetooth_connection_service.dart';
import '../../../core/bluetooth/bluetooth_connection_state.dart';
import '../comunicacio/client_evo.dart';
import '../comunicacio/connexio_rapida.dart';
import '../comunicacio/cua_missatges.dart';
import '../comunicacio/enllac_bluetooth.dart';
import '../comunicacio/errors.dart';
import '../comunicacio/ultim_valor.dart';
import 'model.dart';

enum FaseSessio {
  /// Encara s'està llegint l'EVO.
  llegint,

  /// Tot llegit: es pot treballar.
  aPunt,

  /// Connectat, però no s'ha pogut llegir.
  error,

  /// S'ha tallat la connexió: no es pot canviar res fins que torni.
  tallada,
}

class SessioEvo {
  const SessioEvo({
    this.fase = FaseSessio.llegint,
    this.progres,
    this.error,
    this.estat = const EstatEvo(),
    this.pendents = const {},
  });

  final FaseSessio fase;

  /// De 0 a 1; null mentre encara no se sap quant hi ha per llegir.
  final double? progres;
  final ErrorComunicacio? error;

  /// El que l'EVO diu que té.
  final EstatEvo estat;

  /// El que l'usuari està movent i l'EVO encara no ha confirmat.
  final Map<IdEstat, CanviValors> pendents;

  bool get potCanviar => fase == FaseSessio.aPunt;

  /// Per pintar: el que té l'EVO amb els controls que s'estan movent a sobre.
  ValorsElement? valors(IdEstat id) {
    final v = estat.valors[id];
    final canvi = pendents[id];
    return v == null || canvi == null ? v : v.amb(canvi);
  }

  SessioEvo amb({
    FaseSessio? fase,
    EstatEvo? estat,
    Map<IdEstat, CanviValors>? pendents,
  }) => SessioEvo(
    fase: fase ?? this.fase,
    progres: progres,
    error: error,
    estat: estat ?? this.estat,
    pendents: pendents ?? this.pendents,
  );
}

final cuaEvoProvider = Provider.autoDispose<CuaMissatges>((ref) {
  final cua = CuaMissatges(ref.watch(enllacEvoProvider));
  ref.onDispose(cua.tanca);
  return cua;
});

final sessioEvoProvider =
    NotifierProvider.autoDispose<ControlSessio, SessioEvo>(ControlSessio.new);

/// L'EVO és qui mana: aquí només hi ha una còpia del que ha contestat.
class ControlSessio extends Notifier<SessioEvo> {
  late CuaMissatges _cua;
  late ClientEvo _client;
  late ConnexioRapida _rapida;
  late UltimValor<IdEstat, CanviValors> _lliscants;

  /// Una lectura nova, o un tall, fa que la que hi havia ja no compti.
  int _lectura = 0;

  @override
  SessioEvo build() {
    _cua = ref.watch(cuaEvoProvider);
    _client = ClientEvo(_cua);
    _rapida = ref.watch(connexioRapidaProvider);
    _lliscants = UltimValor(
      envia: _enviaValors,
      ajunta: (vell, nou) => {...vell, ...nou},
    );
    ref.listen(bluetoothConnectionServiceProvider, (abans, ara) {
      if (abans?.status == BluetoothConnectionStatus.connected &&
          ara.status != BluetoothConnectionStatus.connected) {
        _lectura++;
        state = SessioEvo(fase: FaseSessio.tallada, estat: state.estat);
        _cua.talla();
      }
    });
    ref.onDispose(() => _lectura++);
    return const SessioEvo();
  }

  /// Llegeix tot el que té l'EVO. Es crida en entrar i en tornar a connectar,
  /// quan ja s'ha comprovat el PIN.
  Future<void> llegeixTot() async {
    final lectura = ++_lectura;
    state = const SessioEvo();
    final deixaRapida = _rapida.demana();
    try {
      final estat = await _llegeix((fet, total) {
        if (lectura == _lectura) state = SessioEvo(progres: fet / total);
      });
      if (lectura != _lectura) return;
      state = SessioEvo(fase: FaseSessio.aPunt, estat: estat);
    } on ErrorComunicacio catch (e) {
      if (lectura != _lectura) return;
      state = SessioEvo(fase: FaseSessio.error, error: e);
    } finally {
      deixaRapida();
    }
  }

  Future<EstatEvo> _llegeix(void Function(int fet, int total) avanca) async {
    final pessebre = await _client.pessebre();
    final nombre = await _client.nombreEscenes();
    final dispositius = <DispositiuEvo>[];
    for (final n in await _client.numerosDispositius()) {
      final d = await _client.dispositiu(n);
      if (d == null) continue;
      final elements = <ElementEvo>[];
      for (final e in await _client.numerosElements(n)) {
        final element = await _client.element((dispositiu: n, element: e));
        if (element != null) elements.add(element);
      }
      dispositius.add(d.ambElements(elements));
    }
    dispositius.sort((a, b) => a.adreca.compareTo(b.adreca));

    // Només les escenes actives: les altres es llegeixen quan s'afegeixen.
    final elements = [for (final d in dispositius) ...d.elements];
    final total = nombre.nombre * (1 + elements.length * 2);
    var fet = 0;
    final escenes = <int, EscenaEvo>{};
    final valors = <IdEstat, ValorsElement>{};
    final transicions = <IdEstat, Transicio>{};
    for (var s = 1; s <= nombre.nombre; s++) {
      escenes[s] = await _client.escena(s);
      avanca(++fet, total);
      for (final e in elements) {
        final id = (element: e.id, escena: s);
        valors[id] = await _client.valors(e, s);
        avanca(++fet, total);
        transicions[id] = await _client.transicio(e.id, s);
        avanca(++fet, total);
      }
    }
    return EstatEvo(
      pessebre: pessebre,
      dispositius: List.unmodifiable(dispositius),
      nombreEscenes: nombre.nombre,
      maxEscenes: nombre.maxim,
      escenes: escenes,
      valors: valors,
      transicions: transicions,
    );
  }

  /// Canvia valors d'un element en una escena. Es pot cridar a cada moviment
  /// d'un control: la pantalla ho ensenya de seguida i a l'EVO hi va un
  /// missatge cada vegada. Si l'EVO no l'accepta, falla i la pantalla torna al
  /// valor que té l'EVO.
  Future<void> posaValors(IdEstat id, CanviValors canvi) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    state = state.amb(
      pendents: {
        ...state.pendents,
        id: {...?state.pendents[id], ...canvi},
      },
    );
    final lectura = _lectura;
    try {
      await _lliscants.posa(id, canvi);
    } finally {
      if (lectura == _lectura && state.pendents.containsKey(id)) {
        state = state.amb(pendents: {...state.pendents}..remove(id));
      }
    }
  }

  Future<void> _enviaValors(IdEstat id, CanviValors canvi) async {
    // Un valor que esperava torn quan s'ha tallat la connexió no s'ha d'enviar
    // més tard, quan torni.
    if (!state.potCanviar) throw const ConnexioTallada();
    final lectura = _lectura;
    final element = state.estat.element(id.element);
    final dispositiu = state.estat.dispositiu(id.element.dispositiu);
    if (element == null || dispositiu == null) {
      throw const ErrorEvo(82, 'element');
    }
    final valors = await _client.posaValors(
      element,
      id.escena,
      dispositiu.adreca,
      canvi,
    );
    if (lectura != _lectura) return;
    state = state.amb(
      estat: state.estat.amb(valors: {...state.estat.valors, id: valors}),
    );
  }

  Future<void> posaTransicio(IdEstat id, Transicio transicio) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    final lectura = _lectura;
    final t = await _client.posaTransicio(id.element, id.escena, transicio);
    if (lectura != _lectura) return;
    state = state.amb(
      estat: state.estat.amb(transicions: {...state.estat.transicions, id: t}),
    );
  }
}
