import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'features/v3/comu/tema.dart';
import 'features/v3/simulador/bluetooth_prova.dart';
import 'features/v3/simulador/eines_prova.dart';
import 'features/v3/simulador/pantalles_prova.dart';
import 'state/providers.dart';

/// L'EVO de prova només és a l'app de prova. Ha de ser const: així, la de la
/// Play Store es compila sense res del simulador.
const _ambEvoDeProva = String.fromEnvironment('FLUTTER_APP_FLAVOR') == 'prova';

void main() {
  registraLlicenciaPoppins();
  runApp(
    ProviderScope(
      overrides: [
        if (_ambEvoDeProva) ...[
          bluetoothConnectionServiceProvider.overrideWith(
            BluetoothAmbProva.new,
          ),
          einesProvaProvider.overrideWithValue(const EinesProvaApp()),
        ],
      ],
      child: const App(),
    ),
  );
}
