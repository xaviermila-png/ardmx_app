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
  CicleAturat? build() {
    // Si l'EVO ja no està configurant, no hi ha res per oferir.
    ref.listen(sessioEvoProvider.select((s) => s.cicle), (_, cicle) {
      if (cicle != null && cicle.configurant == 0) state = null;
    });
    return null;
  }

  void posa(CicleAturat? cicle) => state = cicle;
}

/// Què farà l'EVO quan deixi de configurar. null si no hi ha res per oferir.
/// [anava]: ja feia el cicle, encara que no s'hagués triat res.
ModeCicle? _queFara(EstatCicle c, {bool anava = false}) => switch (c.desat) {
  QueHaDeFer.automatic => ModeCicle.automatic,
  QueHaDeFer.polsador => ModeCicle.polsador,
  QueHaDeFer.escenaFixa => ModeCicle.escenaFixa,
  QueHaDeFer.noTriat => anava ? ModeCicle.manual : null,
};

/// L'EVO s'ha quedat configurant, i en desconnectar s'ha de dir.
bool quedaConfigurant(WidgetRef ref) {
  if (ref.read(cicleAturatProvider) != null) return true;
  final c = ref.read(sessioEvoProvider).cicle;
  return c != null && c.configurant > 0 && c.desat != QueHaDeFer.noTriat;
}

/// Es crida abans de deixar de configurar escenes, o de desconnectar. Si s'ha
/// aturat el cicle, ofereix de tornar-lo a engegar. Torna false si s'ha de
/// quedar on era.
Future<bool> surtDEscenes(
  BuildContext context,
  WidgetRef ref, {
  bool desconnecta = false,
}) async {
  var aturat = ref.read(cicleAturatProvider);
  if (aturat != null && aturat.haDitNo && !desconnecta) return true;
  final memoria = ref.read(cicleAturatProvider.notifier);
  final control = ref.read(sessioEvoProvider.notifier);
  final sessio = ref.read(sessioEvoProvider);
  final teCicle = sessio.estat.teCicle;
  var cicle = sessio.cicle;
  try {
    // Si l'EVO s'ha reiniciat, pot ser que ja torni a fer el que toca.
    final fet = teCicle
        ? (cicle = await control.llegeixCicle()).configurant == 0
        : aturat != null && await control.cicleAntic() != null;
    if (fet) {
      memoria.posa(null);
      return true;
    }
  } on ErrorComunicacio {
    // Es pregunta igualment.
  }
  if (teCicle && cicle != null) {
    final mode = _queFara(cicle, anava: aturat?.mode == ModeCicle.manual);
    aturat = mode == null
        ? null
        : (mode: mode, haDitNo: aturat?.haDitNo ?? false);
  }
  if (aturat == null) return true;
  final mode = aturat.mode;
  final polsador = mode == ModeCicle.polsador;
  final fixa = mode == ModeCicle.escenaFixa;
  // Amb una sola escena no hi ha res per repetir.
  if (!polsador && !fixa && sessio.estat.nombreEscenes < 2) return true;
  if (!context.mounted) return false;

  Future<bool> engega() async {
    final fet = await intenta(
      context,
      sessio.estat,
      () => !teCicle
          ? control.engegaCicleAntic(mode)
          : mode == ModeCicle.manual
          ? control.engega()
          : control.fesElDesat(),
    );
    if (fet) memoria.posa(null);
    return fet;
  }

  // Si ja es veu l'escena fixa, tornar-hi no canvia cap llum.
  if (fixa && cicle!.escenaFixa == cicle.configurant) return engega();

  final ara = sessio.nomEscena(sessio.escena);
  final (titol, detall, no, si) = switch (mode) {
    ModeCicle.polsador => (
      TextosV3.tornaPolsador,
      TextosV3.tornaPolsadorDetall,
      TextosV3.deixaParat,
      TextosV3.activaPolsador,
    ),
    ModeCicle.escenaFixa => (
      TextosV3.vesFixa,
      TextosV3.vesFixaDetall(sessio.nomEscena(cicle!.escenaFixa), ara),
      TextosV3.deixaAixi,
      TextosV3.tornaHi,
    ),
    _ => (
      TextosV3.tornaCicle,
      TextosV3.tornaCicleDetall(ara),
      TextosV3.deixaParat,
      TextosV3.engegaCicle,
    ),
  };
  final resposta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titol),
      scrollable: true,
      constraints: MidesV3.dialeg,
      content: Text(
        teCicle && desconnecta && mode != ModeCicle.manual
            ? '$detall${TextosV3.cincMinuts}'
            : detall,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(no),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(si),
        ),
      ],
    ),
  );
  if (resposta == null || !context.mounted) return false;
  if (resposta) return engega();
  memoria.posa((mode: mode, haDitNo: true));
  return true;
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
      // Què s'aturarà, si és que s'atura res; i què s'oferirà en sortir.
      ModeCicle? atura, ofereix;
      if (ref.read(sessioEvoProvider).estat.teCicle) {
        final c = await control.llegeixCicle();
        atura = switch (c.marxa) {
          MarxaCicle.engegat || MarxaCicle.pausa => ModeCicle.automatic,
          MarxaCicle.esperaPolsador => ModeCicle.polsador,
          MarxaCicle.aturat => null,
        };
        // Si ja configurava, val el que ja es recorda.
        if (c.configurant == 0) ofereix = _queFara(c, anava: c.girant);
      } else {
        atura = ofereix = await control.cicleAntic();
      }
      if (!mounted) return;
      if (atura != null) {
        final polsador = atura == ModeCicle.polsador;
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
      }
      await control.mostraEscena(ref.read(sessioEvoProvider).escena);
      if (!mounted) return;
      if (ofereix != null) {
        ref.read(cicleAturatProvider.notifier).posa((
          mode: ofereix,
          haDitNo: false,
        ));
      }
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
