import 'dart:async';
import 'dart:convert';

import 'package:ardmx/core/bluetooth/bluetooth_connection_service.dart';
import 'package:ardmx/core/bluetooth/bluetooth_connection_state.dart';
import 'package:ardmx/routing/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ardmx/features/v3/configuracio/fitxers.dart';
import 'package:ardmx/features/v3/simulador/bluetooth_prova.dart';
import 'package:ardmx/features/v3/simulador/eines_prova.dart';
import 'package:ardmx/features/v3/simulador/evo_simulat.dart';
import 'package:ardmx/features/v3/simulador/pantalles_prova.dart';

/// El servei de Bluetooth de debò, però amb un EVO simulat a l'altra banda.
class BluetoothSimulat extends BluetoothConnectionService {
  BluetoothSimulat(this.evo);

  final EvoSimulat evo;
  static const aparell = DiscoveredDevice(address: 'AA', name: 'ARDMXEVO');

  @override
  Stream<List<int>> get incomingBytes => evo.entrada;

  @override
  Stream<List<DiscoveredDevice>> get bleScanResults =>
      Stream.value(const [aparell]);

  @override
  Future<void> startBleScan() async {}

  @override
  Future<String?> lastKnownDeviceAddress() async => null;

  bool get _connectat => state.status == BluetoothConnectionStatus.connected;

  void _posa(BluetoothConnectionStatus status) =>
      state = BluetoothConnectionState(
        status: status,
        deviceName: aparell.name,
        deviceAddress: aparell.address,
      );

  @override
  Future<void> connect(DiscoveredDevice device) async {
    evo.autenticat = false;
    _posa(BluetoothConnectionStatus.connected);
  }

  @override
  Future<void> disconnect() async => cau();

  /// Com si l'EVO s'hagués quedat sense corrent.
  void cau() => _posa(BluetoothConnectionStatus.disconnected);

  @override
  void send(String raw) {
    if (_connectat) evo.rep(raw);
  }

  @override
  Future<void> sendAcknowledged(List<int> bytes) async {
    if (!_connectat) throw StateError('Sense connexió');
    evo.rep(utf8.decode(bytes));
  }

  @override
  Future<void> requestFastConnection(bool fast) => evo.posaRapida(fast);
}

void preparaPlataforma() {
  SharedPreferences.setMockInitialValues({});
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'),
        (crida) async => crida.method == 'requestPermissions'
            ? {for (final p in crida.arguments as List) p as int: 1}
            : null,
      );
}

/// Sense buscar aparells de debò.
class BluetoothAmbProvaDeTest extends BluetoothAmbProva {
  BluetoothAmbProvaDeTest({super.rellotge});

  @override
  Stream<List<DiscoveredDevice>> get bleScanResults => Stream.value(const []);
  @override
  Future<void> startBleScan() async {}
}

/// L'app, des de la pantalla d'inici, amb l'EVO de prova o sense. [permis] és
/// el de Bluetooth.
Future<BluetoothAmbProva> obreAmbProva(
  WidgetTester tester, {
  required int Function() rellotge,
  bool ambProva = true,
  bool permis = true,
  bool prepara = true,
  ThemeData? tema,
}) async {
  if (prepara) preparaPlataforma();
  if (!permis) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (c) async => c.method == 'requestPermissions'
          ? {for (final p in c.arguments as List) p as int: 0}
          : null,
    );
  }
  final b = BluetoothAmbProvaDeTest(rellotge: rellotge);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        bluetoothConnectionServiceProvider.overrideWith(() => b),
        if (ambProva)
          einesProvaProvider.overrideWithValue(const EinesProvaApp()),
      ],
      child: MaterialApp(
        theme: tema,
        debugShowCheckedModeBanner: false,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    ),
  );
  await espera(tester);
  return b;
}

/// Deixa passar un segon. pumpAndSettle no serveix: s'atura quan no hi ha res
/// per pintar, encara que falti la resposta de l'EVO.
Future<void> espera(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    // Alguns futurs (cancel·lar una subscripció) són de fora del rellotge
    // simulat i només avancen amb el de debò.
    if (i % 5 == 0) await tester.runAsync(() => Future<void>.value());
  }
}

/// L'app sencera, des de la pantalla d'inici, amb un EVO simulat. S'obre pel
/// Menú Principal; si [seccio] no és null, després hi va per Configuració.
Future<BluetoothSimulat> obreApp(
  WidgetTester tester,
  EvoSimulat evo, {
  String? seccio,
  Fitxers? fitxers,
}) async {
  preparaPlataforma();
  final bluetooth = BluetoothSimulat(evo);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bluetoothConnectionServiceProvider.overrideWith(() => bluetooth),
        if (fitxers != null) fitxersProvider.overrideWithValue(fitxers),
      ],
      child: const MaterialApp(
        debugShowCheckedModeBanner: false,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    ),
  );
  await espera(tester);
  await tester.tap(find.text('Connectar'));
  await espera(tester);
  if (seccio != null) await vesA(tester, seccio);
  return bluetooth;
}

/// Torna a Configuració, si no hi és, i hi obre [seccio].
Future<void> vesA(WidgetTester tester, String seccio) async {
  for (var i = 0; i < 3 && !_som('Configuració'); i++) {
    if (_som('Menú Principal')) {
      final boto = find.text('Configuració');
      await tester.ensureVisible(boto);
      await tester.pump();
      await tester.tap(boto);
    } else {
      await tester.binding.handlePopRoute();
    }
    await espera(tester);
  }
  final boto = find.text(seccio);
  await tester.ensureVisible(boto);
  await tester.pump();
  await tester.tap(boto);
  await espera(tester);
}

bool _som(String titol) => find
    .descendant(of: find.byType(AppBar), matching: find.text(titol))
    .evaluate()
    .isNotEmpty;
