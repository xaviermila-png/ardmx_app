import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/bluetooth/bluetooth_connection_service.dart';

/// El que les pantalles ensenyen de l'EVO de prova. Només existeix a l'app de
/// prova: main.dart l'hi posa. A la de la Play Store és null, i no hi queda res
/// del simulador.
abstract interface class EinesProva {
  /// L'EVO de prova, com si fos un aparell trobat.
  DiscoveredDevice get aparell;

  /// Per a la pantalla de connexió. [obert] si ja hi està connectada.
  Widget boto({required bool obert, required VoidCallback? onPressed});

  /// Recorda que no és un EVO de debò.
  Widget franja({VoidCallback? onLlums});

  /// La pantalla «Veure els llums».
  Widget llums();
}

final einesProvaProvider = Provider<EinesProva?>((ref) => null);
