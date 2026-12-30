import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/bluetooth/bluetooth_connection_service.dart';
import '../../../core/bluetooth/bluetooth_connection_state.dart';
import 'evo_simulat.dart';
import 'exemple.dart';

/// El Bluetooth de sempre i, a més, l'EVO de prova: un aparell que no hi és, i
/// que contesta el simulador. Amb els altres aparells no canvia res.
class BluetoothAmbProva extends BluetoothConnectionService {
  BluetoothAmbProva({int Function()? rellotge})
    : _rellotge = rellotge ?? _deDebo();

  static const aparell = DiscoveredDevice(
    address: 'evo-de-prova',
    name: 'EVO de prova',
  );
  static const _clau = 'evo_de_prova';

  /// Microsegons que no van mai enrere, encara que el mòbil canviï d'hora.
  static int Function() _deDebo() {
    final r = Stopwatch()..start();
    return () => r.elapsedMicroseconds;
  }

  final int Function() _rellotge;
  final _entrada = StreamController<List<int>>.broadcast();

  /// Null fins al primer cop que s'hi connecta. Després continua engegat, també
  /// sense connexió, com un de debò.
  EvoSimulat? evo;
  Timer? _loop;
  String? _desat;

  bool get _hiEs =>
      state.deviceAddress == aparell.address &&
      state.status == BluetoothConnectionStatus.connected;

  @override
  Stream<List<int>> get incomingBytes => _entrada.stream;

  @override
  BluetoothConnectionState build() {
    final inicial = super.build();
    final deDebo = super.incomingBytes.listen(_entrada.add);
    ref.onDispose(() {
      _loop?.cancel();
      deDebo.cancel();
      evo?.tanca();
      _entrada.close();
    });
    return inicial;
  }

  Future<EvoSimulat> _engega() async {
    if (evo case final e?) return e;
    final prefs = await SharedPreferences.getInstance();
    final nou = EvoSimulat(rellotge: _rellotge)..mida = 180;
    _desat = prefs.getString(_clau);
    try {
      nou.carrega(jsonDecode(_desat!) as Map<String, dynamic>);
      evo = nou;
    } catch (_) {
      // La primera vegada, o si el que hi ha desat no es pot llegir.
      evo = EvoSimulat(rellotge: _rellotge)..mida = 180;
      posaExemple(evo!);
      evo!.reinicia();
    }
    evo!.entrada.listen(_entrada.add);
    var voltes = 0;
    _loop = Timer.periodic(const Duration(milliseconds: 25), (_) {
      evo!.volta();
      // Com el firmware, desa al cap de mig segon.
      if (++voltes % 20 == 0) unawaited(desa());
    });
    return evo!;
  }

  /// Desa al mòbil el que té l'EVO de prova, si ha canviat.
  Future<void> desa() async {
    final ara = jsonEncode(evo!.desa());
    if (ara == _desat) return;
    _desat = ara;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clau, ara);
  }

  /// Treu i torna el corrent. L'app perd la connexió, com amb un de debò.
  Future<void> reinicia() async {
    await desa();
    evo!
      ..connectat = false
      ..reinicia();
    if (!_hiEs) return;
    state = BluetoothConnectionState(
      status: BluetoothConnectionStatus.disconnected,
      deviceName: aparell.name,
      deviceAddress: aparell.address,
    );
  }

  /// Esborra el que s'hi hagi canviat i hi torna a posar l'exemple.
  Future<void> tornaALExemple() async {
    final exemple = EvoSimulat();
    posaExemple(exemple);
    evo!.carrega(
      jsonDecode(jsonEncode(exemple.desa())) as Map<String, dynamic>,
    );
    await desa();
  }

  @override
  Future<void> connect(DiscoveredDevice device) async {
    if (device.address != aparell.address) return super.connect(device);
    final e = await _engega();
    e.connectat = true;
    state = BluetoothConnectionState(
      status: BluetoothConnectionStatus.connected,
      deviceName: aparell.name,
      deviceAddress: aparell.address,
    );
  }

  @override
  Future<void> disconnect() async {
    if (!_hiEs) return super.disconnect();
    evo!.connectat = false;
    state = const BluetoothConnectionState(
      status: BluetoothConnectionStatus.disconnected,
    );
  }

  @override
  void send(String raw) => _hiEs ? evo!.rep(raw) : super.send(raw);

  @override
  Future<void> sendAcknowledged(List<int> bytes) =>
      _hiEs ? evo!.envia(bytes) : super.sendAcknowledged(bytes);

  @override
  Future<void> requestFastConnection(bool fast) async {
    if (!_hiEs) return super.requestFastConnection(fast);
  }
}
