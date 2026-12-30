import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/textos.dart';
import '../comunicacio/client_evo.dart';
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
    return _sessio.fesFeinaEscenes(TextosV3.afegintEscena, {nova}, (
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
    return _sessio.fesFeinaEscenes(TextosV3.traientEscena, {ultima}, (
      client,
    ) async {
      final vista = _sessio.escenaVista;
      await client.posaNombreEscenes(ultima - 1);
      // Canviar-ne el nombre fa que l'EVO ensenyi la primera.
      await client.mostraEscena(vista < ultima ? vista : ultima - 1);
    });
  }

  /// Els colors i les intensitats de tots els llums. El nom, les durades i les
  /// transicions de [desti] no es toquen.
  Future<void> copia(int origen, int desti) =>
      _sessio.fesFeinaEscenes(TextosV3.copiantEscena, {desti}, (client) async {
        await _perElement(client, (d, e) async {
          final v = await client.valors(e, origen);
          await client.posaValors(e, desti, d.adreca, v.tots);
        });
      });

  /// Com [copia], en tots dos sentits, i els noms també. L'ordre del cicle
  /// canvia, però no quant dura cada lloc.
  Future<void> bescanvia(int a, int b) => _sessio.fesFeinaEscenes(
    TextosV3.bescanviantEscenes,
    {a, b},
    (client) async {
      await _perElement(client, (d, e) async {
        final va = await client.valors(e, a);
        final vb = await client.valors(e, b);
        await client.posaValors(e, a, d.adreca, vb.tots);
        await client.posaValors(e, b, d.adreca, va.tots);
      });
      final ea = await client.escena(a), eb = await client.escena(b);
      if (ea.nom == eb.nom) return;
      await client.posaEscena(ea.ambNom(eb.nom));
      await client.posaEscena(eb.ambNom(ea.nom));
    },
  );

  Future<void> _perElement(
    ClientEvo client,
    Future<void> Function(DispositiuEvo, ElementEvo) feina,
  ) async {
    for (final d in _sessio.estatEvo.dispositius) {
      for (final e in d.elements) {
        await feina(d, e);
      }
    }
  }
}
