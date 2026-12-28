import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/bluetooth/bluetooth_connection_service.dart';
import '../../../core/bluetooth/bluetooth_connection_state.dart';
import 'enllac.dart';
import 'enllac_bluetooth.dart';

/// Demana una connexió ràpida mentre algú la necessiti (la lectura, la
/// pantalla d'Escenes) i torna a la normal quan ja no la vol ningú: gasta més
/// bateria. És només una petició: si el mòbil no la concedeix, tot va igual
/// però més a poc a poc.
class ConnexioRapida {
  ConnexioRapida(this._enllac);

  final EnllacEvo _enllac;
  int _qui = 0;

  /// Torna la funció per dir que ja no cal. Cridar-la dues vegades no fa res.
  VoidCallback demana() {
    if (++_qui == 1) unawaited(_posa(true));
    var deixada = false;
    return () {
      if (deixada) return;
      deixada = true;
      if (--_qui == 0) unawaited(_posa(false));
    };
  }

  /// Una connexió nova comença sempre a velocitat normal.
  void haConnectat() {
    if (_qui > 0) unawaited(_posa(true));
  }

  Future<void> _posa(bool rapida) async {
    try {
      await _enllac.posaRapida(rapida);
    } catch (e) {
      debugPrint('Connexió ràpida ($rapida) no concedida: $e');
    }
  }
}

final connexioRapidaProvider = Provider.autoDispose<ConnexioRapida>((ref) {
  final rapida = ConnexioRapida(ref.watch(enllacEvoProvider));
  ref.listen(bluetoothConnectionServiceProvider, (abans, ara) {
    if (abans?.status != BluetoothConnectionStatus.connected &&
        ara.status == BluetoothConnectionStatus.connected) {
      rapida.haConnectat();
    }
  });
  return rapida;
});
