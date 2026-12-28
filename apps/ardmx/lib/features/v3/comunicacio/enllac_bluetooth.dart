import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/bluetooth/bluetooth_connection_service.dart';
import 'enllac.dart';

/// L'únic fitxer de la v3 que sap que hi ha un Bluetooth.
class EnllacBluetooth implements EnllacEvo {
  const EnllacBluetooth(this._servei);

  final BluetoothConnectionService _servei;

  @override
  Stream<List<int>> get entrada => _servei.incomingBytes;

  @override
  Future<void> envia(List<int> bytes) => _servei.sendAcknowledged(bytes);

  @override
  Future<void> posaRapida(bool rapida) => _servei.requestFastConnection(rapida);
}

final enllacEvoProvider = Provider<EnllacEvo>(
  (ref) =>
      EnllacBluetooth(ref.watch(bluetoothConnectionServiceProvider.notifier)),
);
