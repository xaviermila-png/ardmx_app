import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/nom_bytes.dart';
import '../comu/textos.dart';
import 'cataleg.dart';
import 'model.dart';
import 'sessio.dart';
import 'xarxa.dart';

final feinesXarxaProvider = Provider.autoDispose<FeinesXarxa>(
  (ref) => FeinesXarxa(ref.watch(sessioEvoProvider.notifier)),
);

/// Els canvis de la Xarxa que necessiten més d'un missatge. Si res falla, es
/// torna a llegir l'EVO i la pantalla ensenya el que hi ha de debò.
///
/// Totes fallen amb un ErrorComunicacio.
class FeinesXarxa {
  const FeinesXarxa(this._sessio);

  final ControlSessio _sessio;

  /// Torna el número del dispositiu nou.
  Future<int> afegeix(ModelAparell model, String nom, int adreca) async {
    final n = _sessio.estatEvo.primerNumeroLliure!;
    await _sessio.fesFeina(TextosV3.afegint, n, (client) async {
      await client.posaDispositiu(
        DispositiuEvo(
          numero: n,
          adreca: adreca,
          canals: model.canals,
          model: model.codi,
          nom: nom,
        ),
      );
      for (final (i, atributs) in model.elements.indexed) {
        await client.posaElement(
          ElementEvo(
            id: (dispositiu: n, element: i + 1),
            nom: model.perSortides ? 'Tira ${i + 1}' : _nomFocus(nom),
            atributs: atributs,
          ),
        );
      }
      if (model.valorsInicials case final valors?) {
        // També a les escenes que encara no es fan servir: si se n'afegeix
        // una, el llum hi ha d'anar igual.
        for (var s = 1; s <= _sessio.estatEvo.maxEscenes; s++) {
          await client.posaFinals(adreca, s, valors);
        }
      }
    });
    return n;
  }

  /// Un focus és un sol llum: porta el nom del dispositiu, si hi cap sencer.
  static String _nomFocus(String nom) =>
      tallaNom(nom, maxBytesNomElement) == nom ? nom : 'Focus';

  /// Els colors, les intensitats i les transicions se'n van amb ell.
  Future<void> canviaAdreca(DispositiuEvo d, int adreca) =>
      _posa(d, adreca, d.nom);

  Future<void> canviaNom(DispositiuEvo d, String nom) =>
      _posa(d, d.adreca, nom);

  Future<void> _posa(DispositiuEvo d, int adreca, String nom) =>
      _sessio.fesFeina(
        TextosV3.canviant,
        d.numero,
        (client) => client.posaDispositiu(
          DispositiuEvo(
            numero: d.numero,
            adreca: adreca,
            canals: d.canals,
            model: d.model,
            nom: nom,
          ),
        ),
      );

  Future<void> treu(DispositiuEvo d) => _sessio.fesFeina(
    TextosV3.traient,
    d.numero,
    (client) => client.treuDispositiu(d.numero),
  );

  /// [noms]: canal -> nom, per a tots els de [Sortida.perSeparar].
  ///
  /// Primer es redueix l'element de més d'un canal a un de sol: si no, l'EVO
  /// diria que els altres canals ja són ocupats.
  Future<void> separa(DispositiuEvo d, Sortida s, Map<int, String> noms) =>
      _sessio.fesFeina(TextosV3.separant, d.numero, (client) async {
        final falten = {...s.perSeparar};
        Future<void> llum(int element, int canal) => client.posaElement(
          ElementEvo(
            id: (dispositiu: d.numero, element: element),
            nom: noms[canal]!,
            atributs: [Atribut('I', canal)],
          ),
        );
        for (final e in s.elements) {
          final canal = e.atributs.first.canal;
          if (!falten.contains(canal)) continue;
          await llum(e.id.element, canal);
          falten.remove(canal);
        }
        final lliures = _numerosLliures(d).iterator;
        for (final canal in falten) {
          lliures.moveNext();
          await llum(lliures.current, canal);
        }
      });

  /// Primer es treuen els que sobren, i després el que queda agafa els tres
  /// canals.
  Future<void> ajunta(DispositiuEvo d, Sortida s, String nom) =>
      _sessio.fesFeina(TextosV3.ajuntant, d.numero, (client) async {
        for (final e in s.elements.skip(1)) {
          await client.treuElement(e.id);
        }
        await client.posaElement(
          ElementEvo(
            id:
                s.elements.firstOrNull?.id ??
                (dispositiu: d.numero, element: _numerosLliures(d).first),
            nom: nom,
            atributs: s.atributsTira,
          ),
        );
      });

  static Iterable<int> _numerosLliures(DispositiuEvo d) {
    final usats = {for (final e in d.elements) e.id.element};
    return Iterable.generate(
      255,
      (i) => i + 1,
    ).where((e) => !usats.contains(e));
  }

  Future<void> canviaNomElement(IdElement id, String nom) =>
      _sessio.posaNomElement(id, nom);
}
