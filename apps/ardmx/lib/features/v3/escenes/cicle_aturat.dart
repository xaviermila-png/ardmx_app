import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../comunicacio/connexio_rapida.dart';
import '../comunicacio/errors.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';

/// El cicle que hi havia engegat quan s'ha ensenyat una escena, per oferir de
/// tornar-lo a engegar. [haDitNo]: ja s'ha ofert en sortir; només es torna a
/// dir en desconnectar.
typedef CicleAturat = ({ModeCicle mode, bool haDitNo});

final cicleAturatProvider =
    NotifierProvider.autoDispose<ControlCicleAturat, CicleAturat?>(
      ControlCicleAturat.new,
    );

class ControlCicleAturat extends Notifier<CicleAturat?> {
  @override
  CicleAturat? build() => null;

  void posa(CicleAturat? cicle) => state = cicle;
}

/// Es crida abans de deixar de configurar escenes, o de desconnectar. Si s'ha
/// aturat el cicle, ofereix de tornar-lo a engegar. Torna false si s'ha de
/// quedar on era.
Future<bool> surtDEscenes(
  BuildContext context,
  WidgetRef ref, {
  bool desconnecta = false,
}) async {
  final aturat = ref.read(cicleAturatProvider);
  if (aturat == null || (aturat.haDitNo && !desconnecta)) return true;
  final memoria = ref.read(cicleAturatProvider.notifier);
  final control = ref.read(sessioEvoProvider.notifier);
  final sessio = ref.read(sessioEvoProvider);
  final polsador = aturat.mode == ModeCicle.polsador;
  // Amb una sola escena no hi ha res per repetir.
  if (!polsador && sessio.estat.nombreEscenes < 2) return true;
  try {
    // Si l'EVO s'ha reiniciat, pot ser que el cicle ja torni a anar.
    if (await control.cicle() != null) {
      memoria.posa(null);
      return true;
    }
  } on ErrorComunicacio {
    // Es pregunta igualment.
  }
  if (!context.mounted) return false;
  final engega = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(polsador ? TextosV3.tornaPolsador : TextosV3.tornaCicle),
      scrollable: true,
      constraints: MidesV3.dialeg,
      content: Text(
        polsador
            ? TextosV3.tornaPolsadorDetall
            : TextosV3.tornaCicleDetall(
                sessio.estat.escenes[sessio.escena]?.nomVisible ??
                    'Escena ${sessio.escena}',
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text(TextosV3.deixaParat),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            polsador ? TextosV3.activaPolsador : TextosV3.engegaCicle,
          ),
        ),
      ],
    ),
  );
  if (engega == null || !context.mounted) return false;
  if (!engega) {
    memoria.posa((mode: aturat.mode, haDitNo: true));
    return true;
  }
  final fet = await intenta(
    context,
    sessio.estat,
    () => control.engegaCicle(aturat.mode),
  );
  if (fet) memoria.posa(null);
  return fet;
}

/// Tot el que configura una escena va aquí a dins: en obrir-se avisa si el
/// cicle està en marxa, ensenya l'escena al pessebre i manté la connexió ràpida
/// perquè el llum segueixi el dit.
class EntradaEscenes extends ConsumerStatefulWidget {
  const EntradaEscenes({
    super.key,
    required this.child,
    required this.cancella,
  });

  final Widget child;

  /// Torna on era, perquè no s'ha volgut aturar el cicle.
  final VoidCallback cancella;

  @override
  ConsumerState<EntradaEscenes> createState() => _EntradaEscenesState();
}

class _EntradaEscenesState extends ConsumerState<EntradaEscenes> {
  late final VoidCallback _deixaRapida;
  bool _dins = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _deixaRapida = ref.read(connexioRapidaProvider).demana();
    WidgetsBinding.instance.addPostFrameCallback((_) => _entra());
  }

  @override
  void dispose() {
    _deixaRapida();
    super.dispose();
  }

  Future<void> _entra() async {
    if (_error != null) setState(() => _error = null);
    final control = ref.read(sessioEvoProvider.notifier);
    try {
      final cicle = await control.cicle();
      if (!mounted) return;
      if (cicle != null) {
        final polsador = cicle == ModeCicle.polsador;
        final segueix = await confirma(
          context,
          titol: polsador ? TextosV3.hiHaPolsador : TextosV3.hiHaCicle,
          detall: polsador
              ? TextosV3.hiHaPolsadorDetall
              : TextosV3.hiHaCicleDetall,
          accio: TextosV3.continua,
        );
        if (!mounted || ref.read(sessioEvoProvider).fase != FaseSessio.aPunt) {
          return;
        }
        if (!segueix) {
          widget.cancella();
          return;
        }
        ref.read(cicleAturatProvider.notifier).posa((
          mode: cicle,
          haDitNo: false,
        ));
      }
      await control.mostraEscena(ref.read(sessioEvoProvider).escena);
      if (mounted) setState(() => _dins = true);
    } on ErrorComunicacio catch (e) {
      if (mounted) setState(() => _error = e.missatge());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dins) return widget.child;
    return Center(
      child: _error == null
          ? const CircularProgressIndicator()
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  Text(_error!, style: EstilsV3.subtitol),
                  FilledButton(
                    onPressed: _entra,
                    child: const Text(TextosV3.tornaAProvar),
                  ),
                ],
              ),
            ),
    );
  }
}
