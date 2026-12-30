import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/textos.dart';
import 'model.dart';
import 'sessio.dart';

final feinesEscenesProvider = Provider.autoDispose<FeinesEscenes>(
  (ref) => FeinesEscenes(ref.watch(sessioEvoProvider.notifier)),
);

/// Què hi ha d'haver a l'escena que s'afegeix.
enum ComencaEscena {
  /// Tot igual que l'última.
  copia,

  /// Tot apagat. Els colors es conserven: en apujar la intensitat, el llum té
  /// el de l'escena d'abans.
  negre,

  /// El que hi havia quan es va treure.
  recupera,
}

/// Afegir i treure escenes. Sempre és l'última: l'EVO només en canvia el
/// nombre. Totes fallen amb un ErrorComunicacio.
class FeinesEscenes {
  const FeinesEscenes(this._sessio);

  final ControlSessio _sessio;

  /// Primer s'omple i després s'activa: si es talla a mitges, el pessebre es
  /// queda com estava.
  Future<void> afegeix(ComencaEscena com) {
    final ultima = _sessio.estatEvo.nombreEscenes;
    final nova = ultima + 1;
    return _sessio.fesFeinaEscenes(TextosV3.afegintEscena, nova, (
      client,
    ) async {
      if (com != ComencaEscena.recupera) {
        for (final d in _sessio.estatEvo.dispositius) {
          for (final e in d.elements) {
            final id = (element: e.id, escena: ultima);
            final estat = _sessio.estatEvo;
            final v = estat.valors[id] ?? await client.valors(e, ultima);
            await client.posaValors(e, nova, d.adreca, {
              ...v.tots,
              if (com == ComencaEscena.negre) ...e.apagat,
            });
            await client.posaTransicio(
              e.id,
              nova,
              com == ComencaEscena.negre
                  ? const Transicio(Corba.lineal, 0, 100)
                  : estat.transicions[id] ??
                        await client.transicio(e.id, ultima),
            );
          }
        }
        // El nom d'una escena que es va treure no val per a la nova.
        final x = await client.escena(nova);
        if (x.nom.isNotEmpty) await client.posaEscena(x.ambNom(''));
      }
      await client.posaNombreEscenes(nova);
      await client.mostraEscena(nova);
    });
  }

  /// No s'esborra: l'EVO la guarda, i es pot recuperar en tornar-la a afegir.
  Future<void> treuUltima() {
    final ultima = _sessio.estatEvo.nombreEscenes;
    return _sessio.fesFeinaEscenes(TextosV3.traientEscena, ultima, (
      client,
    ) async {
      final vista = _sessio.escenaVista;
      await client.posaNombreEscenes(ultima - 1);
      // Canviar-ne el nombre fa que l'EVO ensenyi la primera.
      await client.mostraEscena(vista < ultima ? vista : ultima - 1);
    });
  }
}
