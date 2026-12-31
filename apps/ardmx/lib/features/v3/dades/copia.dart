import 'dart:convert';

import '../comu/nom_bytes.dart';
import '../comunicacio/client_evo.dart';
import '../comunicacio/errors.dart';
import 'model.dart';

/// El fitxer no es pot importar. No s'ha tocat res de l'EVO.
class FitxerDolent implements Exception {
  const FitxerDolent(this.missatge);

  static const noEsDeLaV3 = FitxerDolent(
    'Aquest fitxer no és una còpia feta amb aquesta app.',
  );
  static const deLaV2 = FitxerDolent(
    'Aquest fitxer és de l’app ARDMX anterior i no diu quins aparells hi ha. '
    'Aquí només es poden importar les còpies fetes amb aquesta app.',
  );
  static const massaNou = FitxerDolent(
    'Aquest fitxer és d’una versió més nova de l’app. Actualitza-la i '
    'torna-ho a provar.',
  );
  static const malmes = FitxerDolent(
    'El fitxer està malmès o incomplet. No s’ha canviat res.',
  );

  final String missatge;

  @override
  String toString() => missatge;
}

/// Tot el que té un EVO, menys el nom Bluetooth i el PIN, que són de l'aparell
/// i no del pessebre. És el que es desa en un fitxer.
class CopiaEvo {
  const CopiaEvo({
    required this.estat,
    required this.descripcio,
    required this.canco,
    required this.volum,
    required this.canals,
    required this.queFa,
    required this.escenaFixa,
    required this.sons,
    this.feta,
  });

  static const _format = 'ardmx-evo-v3', _versio = 1;

  /// Amb les 8 escenes, també les que no es fan servir.
  final EstatEvo estat;
  final String descripcio;
  final int canco, volum;

  /// Quants canals envia l'EVO. Pot passar de l'últim aparell.
  final int canals;
  final QueHaDeFer queFa;
  final int escenaFixa;
  final List<SoProgramat> sons;
  final DateTime? feta;

  String get text => const JsonEncoder.withIndent(' ').convert({
    'format': _format,
    'versio': _versio,
    'feta': feta?.toIso8601String(),
    ..._contingut,
  });

  String get nomFitxer {
    final net = estat.pessebre
        .replaceAll(RegExp(r'[<>:"/\\|?*.\x00-\x1F]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    final dia = feta?.toIso8601String().substring(0, 10);
    return '${['ardmx_v3', if (net.isNotEmpty) net, ?dia].join('_')}.json';
  }

  /// Hi ha el mateix que a [altra]. Si no s'havia triat què ha de fer el
  /// pessebre no es mira: l'EVO no pot tornar a «no triat».
  bool igual(CopiaEvo altra) {
    Map<String, Object?> net(CopiaEvo c) => {
      ...c._contingut,
    }..removeWhere((clau, _) => clau == 'queFa' && queFa == QueHaDeFer.noTriat);
    return jsonEncode(net(this)) == jsonEncode(net(altra));
  }

  Map<String, Object?> get _contingut => {
    'pessebre': estat.pessebre,
    'descripcio': descripcio,
    'canco': canco,
    'volum': volum,
    'canals': canals,
    'queFa': {'tipus': queFa.name, 'escena': escenaFixa},
    'nombreEscenes': estat.nombreEscenes,
    // Temps en dècimes de segon.
    'escenes': [
      for (var s = 1; s <= estat.maxEscenes; s++)
        {
          'nom': estat.escenes[s]!.nom,
          'durada': estat.escenes[s]!.durada,
          'transicio': estat.escenes[s]!.transicio,
        },
    ],
    'aparells': [
      for (final d in estat.dispositius)
        {
          'numero': d.numero,
          'adreca': d.adreca,
          'canals': d.canals,
          'model': d.model,
          'nom': d.nom,
          'llums': [
            for (final e in d.elements)
              {
                'numero': e.id.element,
                'nom': e.nom,
                'atributs': [for (final a in e.atributs) '$a'],
                'escenes': [
                  for (var s = 1; s <= estat.maxEscenes; s++)
                    _llum((element: e.id, escena: s)),
                ],
              },
          ],
        },
    ],
    'sonsProgramats': [
      for (final s in sons)
        {
          'numero': s.numero,
          'moment': s.moment,
          'durada': s.durada,
          'pista': s.pista,
          'canal': s.canal,
          'valor': s.valor,
        },
    ],
  };

  Map<String, Object?> _llum(IdEstat id) {
    final v = estat.valors[id]!, t = estat.transicions[id]!;
    return {
      'valors': v.valors,
      'intensitat': ?v.intensitat,
      'corba': t.corba.name,
      'inici': t.inici,
      'fi': t.fi,
    };
  }

  /// Comprova tot el fitxer: si torna, l'EVO ho ha d'acceptar tot. Si no, falla
  /// amb un [FitxerDolent].
  factory CopiaEvo.llegeix(String text) {
    final Object? d;
    try {
      // Alguns editors hi posen una marca al davant.
      d = jsonDecode(text.startsWith('\uFEFF') ? text.substring(1) : text);
    } on FormatException {
      throw FitxerDolent.noEsDeLaV3;
    }
    if (d is! Map<String, dynamic>) throw FitxerDolent.noEsDeLaV3;
    if (d['format'] != _format) {
      throw d.containsKey('versio_esquema') || d.containsKey('numero_canals')
          ? FitxerDolent.deLaV2
          : FitxerDolent.noEsDeLaV3;
    }
    if (d['versio'] case final int v when v > _versio) {
      throw FitxerDolent.massaNou;
    }
    try {
      return _llegeix(d);
    } on FitxerDolent {
      rethrow;
    } catch (_) {
      // Falta una dada o és d'un altre tipus.
      throw FitxerDolent.malmes;
    }
  }

  static void _cal(bool be) {
    if (!be) throw FitxerDolent.malmes;
  }

  static int _enter(Object? x, int minim, int maxim) {
    final n = x! as int;
    _cal(n >= minim && n <= maxim);
    return n;
  }

  /// Un text que l'EVO tornarà igual.
  static String _nom(Object? x, int maxBytes) {
    final t = x! as String;
    _cal(tallaNom(t, maxBytes) == t);
    return t;
  }

  static CopiaEvo _llegeix(Map<String, dynamic> d) {
    final escenes = <int, EscenaEvo>{};
    for (final (i, e) in (d['escenes'] as List).indexed) {
      escenes[i + 1] = EscenaEvo(
        numero: i + 1,
        nom: _nom(e['nom'], maxBytesNomEscena),
        durada: _enter(e['durada'], 1, maxCicle),
        transicio: _enter(e['transicio'], 1, maxCicle),
      );
    }
    _cal(escenes.length == maxEscenesFitxer);
    final nombre = _enter(d['nombreEscenes'], 1, maxEscenesFitxer);
    int temps(EscenaEvo e) => e.durada + e.transicio;
    if (escenes.values.any((e) => temps(e) > maxCicle) ||
        escenes.values.take(nombre).fold(0, (n, e) => n + temps(e)) >
            maxCicle) {
      throw const FitxerDolent(
        'El cicle d’aquest fitxer passa de 70 minuts, i l’EVO no l’admet.',
      );
    }

    final valors = <IdEstat, ValorsElement>{};
    final transicions = <IdEstat, Transicio>{};
    final dispositius = <DispositiuEvo>[];
    for (final a in d['aparells'] as List) {
      final numero = _enter(a['numero'], 1, maxDispositius);
      final adreca = _enter(a['adreca'], 1, maxCanals);
      final canals = _enter(a['canals'], 1, maxCanals - adreca + 1);
      _cal(
        dispositius.every(
          (x) =>
              x.numero != numero &&
              (x.ultimCanal < adreca || x.adreca > adreca + canals - 1),
        ),
      );
      final elements = <ElementEvo>[];
      final ocupats = <int>{};
      for (final l in a['llums'] as List) {
        final id = (dispositiu: numero, element: _enter(l['numero'], 1, 255));
        _cal(elements.every((x) => x.id != id));
        final atributs = <Atribut>[];
        for (final t in l['atributs'] as List) {
          final m = RegExp(r'^([IRGBWEX]):(\d{1,3})$').firstMatch(t as String)!;
          final atribut = Atribut(m[1]!, _enter(int.parse(m[2]!), 1, canals));
          _cal(ocupats.add(atribut.canal));
          _cal(
            atribut.tipus == 'X' ||
                atributs.every((x) => x.tipus != atribut.tipus),
          );
          atributs.add(atribut);
        }
        _cal(atributs.isNotEmpty);
        // Els valors van en l'ordre dels canals, com els dona l'EVO.
        for (var i = 1; i < atributs.length; i++) {
          _cal(atributs[i - 1].canal < atributs[i].canal);
        }
        final e = ElementEvo(
          id: id,
          nom: _nom(l['nom'], maxBytesNomElement),
          atributs: List.unmodifiable(atributs),
        );
        elements.add(e);
        final perEscena = l['escenes'] as List;
        _cal(perEscena.length == maxEscenesFitxer);
        for (final (i, x) in perEscena.indexed) {
          final v = [for (final n in x['valors'] as List) _enter(n, 0, 255)];
          _cal(v.length == atributs.length);
          _cal((x['intensitat'] != null) == e.intensitatVirtual);
          final corba = Corba.values.byName(x['corba'] as String);
          final inici = _enter(x['inici'], 0, 100);
          final fi = _enter(x['fi'], inici, 100);
          _cal(corba != Corba.salt || inici == fi);
          valors[(element: id, escena: i + 1)] = ValorsElement(
            List.unmodifiable(v),
            e.intensitatVirtual ? _enter(x['intensitat'], 0, 255) : null,
          );
          transicions[(element: id, escena: i + 1)] = Transicio(
            corba,
            inici,
            fi,
          );
        }
      }
      dispositius.add(
        DispositiuEvo(
          numero: numero,
          adreca: adreca,
          canals: canals,
          model: _nom(a['model'], 32),
          nom: _nom(a['nom'], maxBytesNomDispositiu),
        ).ambElements(elements),
      );
    }

    final sons = <SoProgramat>[];
    for (final s in d['sonsProgramats'] as List) {
      final so = SoProgramat(
        numero: _enter(s['numero'], 0, maxSons - 1),
        moment: _enter(s['moment'], 0, 65535),
        durada: _enter(s['durada'], 0, 65535),
        pista: _enter(s['pista'], 0, 255),
        canal: _enter(s['canal'], 0, maxCanals),
        valor: _enter(s['valor'], 0, 255),
      );
      _cal(!so.buit && sons.every((x) => x.numero < so.numero));
      sons.add(so);
    }

    final queFa = QueHaDeFer.values.byName(d['queFa']['tipus'] as String);
    final fixa = queFa == QueHaDeFer.escenaFixa;
    final estat = const EstatEvo(maxEscenes: maxEscenesFitxer).amb(
      pessebre: _nom(d['pessebre'], maxBytesPessebre),
      nombreEscenes: nombre,
      dispositius: dispositius,
      escenes: escenes,
      valors: valors,
      transicions: transicions,
    );
    return CopiaEvo(
      estat: estat,
      descripcio: _nom(d['descripcio'], maxBytesDescripcio),
      canco: _enter(d['canco'], 0, maxCanco),
      volum: _enter(d['volum'], 0, maxVolum),
      canals: _enter(
        d['canals'],
        estat.dispositius.lastOrNull?.ultimCanal ?? 1,
        maxCanals,
      ),
      queFa: queFa,
      escenaFixa: _enter(d['queFa']['escena'], fixa ? 1 : 0, fixa ? nombre : 0),
      sons: sons,
      feta: DateTime.tryParse(d['feta'] as String? ?? ''),
    );
  }

  /// Ho llegeix tot de l'EVO. No hi canvia res. [progres] va de 0 a 1.
  static Future<CopiaEvo> delEvo(
    ClientEvo client,
    void Function(double) progres,
  ) async {
    final pessebre = await client.pessebre();
    final descripcio = await client.descripcio();
    final canco = await client.canco(), volum = await client.volum();
    final canals = await client.nombreCanals();
    final cicle = await client.cicle();
    final nombre = await client.nombreEscenes();
    final dispositius = <DispositiuEvo>[];
    for (final n in await client.numerosDispositius()) {
      if (await client.dispositiuSencer(n) case final d?) dispositius.add(d);
    }
    final escenes = <int, EscenaEvo>{};
    final valors = <IdEstat, ValorsElement>{};
    final transicions = <IdEstat, Transicio>{};
    for (var s = 1; s <= nombre.maxim; s++) {
      escenes[s] = await client.escena(s);
      for (final d in dispositius) {
        var desDe = 0;
        do {
          final tros = await client.trosEscena(d, s, desDe);
          for (final MapEntry(key: e, value: (v, t)) in tros.elements.entries) {
            valors[(element: e, escena: s)] = v;
            transicions[(element: e, escena: s)] = t;
          }
          desDe = tros.segueix;
        } while (desDe != 0);
        // Una còpia incompleta no serveix.
        for (final e in d.elements) {
          if (!valors.containsKey((element: e.id, escena: s))) {
            throw const ErrorEvo(89, 'element');
          }
        }
      }
      progres(s / nombre.maxim);
    }
    final sons = <SoProgramat>[];
    for (var i = 0; i < maxSons; i++) {
      final so = await client.so(i);
      if (!so.buit) sons.add(so);
    }
    return CopiaEvo(
      estat: EstatEvo(maxEscenes: nombre.maxim).amb(
        pessebre: pessebre,
        nombreEscenes: nombre.nombre,
        dispositius: dispositius,
        escenes: escenes,
        valors: valors,
        transicions: transicions,
      ),
      descripcio: descripcio,
      canco: canco,
      volum: volum,
      canals: canals,
      queFa: cicle.desat,
      escenaFixa: cicle.escenaFixa,
      sons: sons,
      feta: DateTime.now(),
    );
  }

  /// Esborra el que hi ha a l'EVO i hi posa això. El deixa configurant
  /// l'escena 1. Si es talla, l'EVO queda a mitges i s'ha de repetir.
  Future<void> alEvo(ClientEvo client, void Function(double) progres) async {
    // La cançó i el reset només els atén mentre es configura.
    await client.mostraEscena(1);
    await client.reset();
    await client.mostraEscena(1);
    // Ara que hi ha 4 escenes: amb una de sola, l'EVO no accepta cap cicle.
    if (queFa == QueHaDeFer.automatic || queFa == QueHaDeFer.polsador) {
      await client.tria(queFa);
    }
    // Amb una sola escena activa, les durades es poden posar en qualsevol ordre
    // sense que el cicle passi del màxim.
    await client.posaNombreEscenes(1);
    for (final e in estat.escenes.values) {
      await client.posaEscena(e);
    }

    final total = estat.elements.length;
    var fets = 0;
    for (final d in estat.dispositius) {
      await client.posaDispositiu(d);
      for (final e in d.elements) {
        await client.posaElement(e);
        for (var s = 1; s <= estat.maxEscenes; s++) {
          final id = (element: e.id, escena: s);
          await client.posaValors(e, s, d.adreca, estat.valors[id]!.tots);
          final t = estat.transicions[id]!;
          // La que ja té un llum nou.
          if (t != const Transicio(Corba.lineal, 0, 100)) {
            await client.posaTransicio(e.id, s, t);
          }
        }
        progres(++fets / total);
      }
    }
    if (await client.nombreCanals() != canals) {
      await client.posaNombreCanals(canals);
      await client.mostraEscena(1);
    }
    await client.posaNombreEscenes(estat.nombreEscenes);
    if (estat.pessebre.isNotEmpty) await client.posaPessebre(estat.pessebre);
    if (descripcio.isNotEmpty) await client.posaDescripcio(descripcio);
    await client.posaVolum(volum);
    for (final s in sons) {
      await client.posaSo(s);
    }
    if (queFa == QueHaDeFer.escenaFixa) await client.tria(queFa, escenaFixa);
    await client.mostraEscena(1);
    await client.posaCanco(canco);
  }
}
