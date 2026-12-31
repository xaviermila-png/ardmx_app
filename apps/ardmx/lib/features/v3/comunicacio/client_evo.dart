import '../dades/model.dart';
import 'cua_missatges.dart';
import 'errors.dart';

/// Els missatges V79 a V89 del firmware v3, amb tipus. Cada mètode torna el que
/// l'EVO diu que ha quedat desat, no el que s'ha demanat.
class ClientEvo {
  const ClientEvo(this._cua);

  final CuaMissatges _cua;

  static final _llista = RegExp(r'^(\d+(,\d+)*)?$');
  static final _atribut = RegExp(r'^([IRGBWEX]):(\d+)$');

  // ---- Paràmetres, com a la v2 ----

  Future<String> pessebre() => _text(68, '?');
  Future<String> posaPessebre(String nom) => _text(68, nom);
  Future<String> descripcio() => _text(69, '?');
  Future<String> posaDescripcio(String text) => _text(69, text);
  Future<String> nomBluetooth() => _text(63, '?');

  /// L'EVO el desa i es reinicia de seguida.
  Future<void> posaNomBluetooth(String nom) =>
      _cua.demana(63, nom, esLaMeva: (r) => r == nom);

  /// Buit si no n'hi ha cap.
  Future<String> pin() => _text(76, '?');

  /// Després de canviar-lo, l'EVO no contesta res més fins que se li torna a
  /// dir.
  Future<void> posaPin(String pin) async {
    await _cua.demana(74, pin, esLaMeva: _be);
    await _cua.demana(73, pin, esLaMeva: _be);
  }

  Future<void> treuPin() => _cua.demana(75, '1', esLaMeva: _be);

  static bool _be(String r) => r == 'OK';

  Future<String> _text(int index, String cos) =>
      _cua.demana(index, cos, esLaMeva: (_) => true);

  /// De 0 a [maxVolum].
  Future<int> volum() => _numero(_vVolum);
  Future<void> posaVolum(int volum) => _posaNumero(_vVolum, volum);

  /// 0: cap.
  Future<int> canco() => _numero(_vCanco);

  /// Només mentre es configura (V85). Sona a la volta següent.
  Future<void> posaCanco(int canco) =>
      _ambParametres(() => _posaNumero(_vCanco, canco));

  /// Quants canals envia.
  Future<int> nombreCanals() => _numero(_vCanals);

  /// Només mentre es configura, i no pot ser menys que l'últim aparell.
  Future<void> posaNombreCanals(int canals) =>
      _ambParametres(() => _posaNumero(_vCanals, canals));

  /// Esborra aparells, llums, escenes, noms i descripció. El que ha de fer el
  /// pessebre, el nom Bluetooth i el PIN es queden. Només mentre es configura.
  Future<void> reset() => _ambParametres(() async {
    await _posaNumero(_vReset, 1);
    // Potser ja l'ha fet quan contesta, i llavors torna a ser 0. Repetir-ho no
    // en fa cap altre: caldria tornar a escriure també [_vReset].
    await _cua.demana(
      _vResetSegur,
      '1\$!V$_vResetSegur=?',
      esLaMeva: _decimal.hasMatch,
    );
    for (var i = 0; await _numero(_vReset) != 0; i++) {
      if (i == 50) throw const SenseResposta();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    await _posaNumero(_vResetSegur, 0);
  });

  /// L'EVO només atén la cançó i el reset amb la pantalla de Paràmetres de
  /// l'app v2 oberta.
  Future<void> _ambParametres(Future<void> Function() feina) async {
    await _posaNumero(_vPantalla, 4);
    try {
      await feina();
    } finally {
      await _posaNumero(_vPantalla, 0);
    }
  }

  // ---- V80: dispositius ----

  Future<List<int>> numerosDispositius() async =>
      _numeros(await _cua.demana(80, '?', esLaMeva: _llista.hasMatch));

  /// Sense els elements. null si no existeix.
  Future<DispositiuEvo?> dispositiu(int n) => _dispositiu(n, '$n');

  /// Amb els elements. null si no existeix.
  Future<DispositiuEvo?> dispositiuSencer(int n) async {
    final d = await dispositiu(n);
    if (d == null) return null;
    final elements = <ElementEvo>[];
    for (final e in await numerosElements(n)) {
      final x = await element((dispositiu: n, element: e));
      if (x != null) elements.add(x);
    }
    return d.ambElements(elements);
  }

  Future<DispositiuEvo> posaDispositiu(DispositiuEvo d) async =>
      (await _dispositiu(
        d.numero,
        '${d.numero}|${d.adreca}|${d.canals}|${d.model}|${d.nom}',
      ))!;

  Future<void> treuDispositiu(int n) => _dispositiu(n, '$n|0');

  Future<DispositiuEvo?> _dispositiu(int n, String cos) async {
    final c = (await _cua.demana(
      80,
      cos,
      esLaMeva: (r) =>
          r == '$n|0' || (r.startsWith('$n|') && r.split('|').length == 5),
    )).split('|');
    if (c.length < 5) return null;
    return DispositiuEvo(
      numero: n,
      adreca: int.parse(c[1]),
      canals: int.parse(c[2]),
      model: c[3],
      nom: c[4],
    );
  }

  // ---- V81: elements ----

  Future<List<int>> numerosElements(int n) async {
    final r = await _cua.demana(
      81,
      '$n',
      esLaMeva: (r) =>
          r.startsWith('$n|') && _llista.hasMatch(r.substring('$n|'.length)),
    );
    return _numeros(r.substring('$n|'.length));
  }

  /// null si no existeix.
  Future<ElementEvo?> element(IdElement id) =>
      _element(id, '${id.dispositiu}|${id.element}');

  Future<ElementEvo> posaElement(ElementEvo e) async => (await _element(
    e.id,
    '${e.id.dispositiu}|${e.id.element}|${e.nom}|${e.atributs.join('|')}',
  ))!;

  Future<void> treuElement(IdElement id) =>
      _element(id, '${id.dispositiu}|${id.element}|');

  Future<ElementEvo?> _element(IdElement id, String cos) async {
    final prefix = '${id.dispositiu}|${id.element}|';
    final r = await _cua.demana(
      81,
      cos,
      esLaMeva: (r) =>
          r.startsWith(prefix) &&
          r
              .substring(prefix.length)
              .split('|')
              .skip(1)
              .every(_atribut.hasMatch),
    );
    final c = r.substring(prefix.length).split('|');
    if (c.length < 2) return null;
    return ElementEvo(
      id: id,
      nom: c.first,
      atributs: List.unmodifiable(
        c.skip(1).map((x) {
          final m = _atribut.firstMatch(x)!;
          return Atribut(m[1]!, int.parse(m[2]!));
        }),
      ),
    );
  }

  // ---- V82 i V79: valors ----

  Future<ValorsElement> valors(ElementEvo e, int escena) =>
      _valors(e, escena, '');

  /// Canvia només els atributs de [canvi]. [adreca] és la del dispositiu.
  ///
  /// Les X van per V79, amb el número de canal: V82 no pot distingir-ne dues i
  /// sempre canviaria la primera.
  Future<ValorsElement> posaValors(
    ElementEvo e,
    int escena,
    int adreca,
    CanviValors canvi,
  ) async {
    var cos = '';
    for (final MapEntry(key: i, value: v) in canvi.entries) {
      if (i == clauIntensitatVirtual) {
        cos += '|I:$v';
      } else if (e.atributs[i].tipus != 'X') {
        cos += '|${e.atributs[i].tipus}:$v';
      } else {
        await posaFinals(adreca + e.atributs[i].canal - 1, escena, [v]);
      }
    }
    return _valors(e, escena, cos);
  }

  Future<ValorsElement> _valors(ElementEvo e, int escena, String canvi) async {
    final prefix = '${e.id.dispositiu}|${e.id.element}|$escena|';
    // Els mateixos atributs, en el mateix ordre: si no, l'element ha canviat.
    final forma = RegExp(
      '^${[...e.atributs.map((a) => a.tipus), if (e.intensitatVirtual) 'I'].map((t) => '$t:(\\d+)').join(r'\|')}\$',
    );
    final r = await _cua.demana(
      82,
      '${prefix.substring(0, prefix.length - 1)}$canvi',
      esLaMeva: (r) =>
          r.startsWith(prefix) && forma.hasMatch(r.substring(prefix.length)),
    );
    final m = forma.firstMatch(r.substring(prefix.length))!;
    final n = e.atributs.length;
    return ValorsElement(
      List.unmodifiable([for (var i = 1; i <= n; i++) int.parse(m[i]!)]),
      e.intensitatVirtual ? int.parse(m[n + 1]!) : null,
    );
  }

  /// V79: valors finals de canals DMX seguits (16 com a màxim).
  Future<List<int>> posaFinals(int canal, int escena, List<int> valors) async {
    final prefix = '$canal|$escena|';
    final r = await _cua.demana(
      79,
      '$prefix${valors.join('|')}',
      esLaMeva: (r) =>
          r.startsWith(prefix) &&
          r.split('|').length == valors.length + 2 &&
          int.tryParse(r.split('|').last) != null,
    );
    return r.split('|').skip(2).map(int.parse).toList();
  }

  // ---- V83: transicions ----

  Future<Transicio> transicio(IdElement id, int escena) =>
      _transicio(id, escena, '');

  Future<Transicio> posaTransicio(IdElement id, int escena, Transicio t) =>
      _transicio(id, escena, '|${t.corba.codi}|${t.inici}|${t.fi}');

  Future<Transicio> _transicio(IdElement id, int escena, String canvi) async {
    final inici = '${id.dispositiu}|${id.element}|$escena';
    final forma = RegExp(
      '^${RegExp.escape(inici)}\\|([0-3])\\|(\\d+)\\|(\\d+)\$',
    );
    final m = forma.firstMatch(
      await _cua.demana(83, '$inici$canvi', esLaMeva: forma.hasMatch),
    )!;
    final codi = int.parse(m[1]!);
    return Transicio(
      Corba.values.firstWhere((c) => c.codi == codi),
      int.parse(m[2]!),
      int.parse(m[3]!),
    );
  }

  // ---- V84 i V85: escenes ----

  static final _nombre = RegExp(r'^0\|(\d+)\|(\d+)$');

  Future<({int nombre, int maxim})> nombreEscenes() => _nombreEscenes('?');

  Future<({int nombre, int maxim})> posaNombreEscenes(int nombre) =>
      _nombreEscenes('0|$nombre');

  Future<({int nombre, int maxim})> _nombreEscenes(String cos) async {
    final m = _nombre.firstMatch(
      await _cua.demana(84, cos, esLaMeva: _nombre.hasMatch),
    )!;
    return (nombre: int.parse(m[1]!), maxim: int.parse(m[2]!));
  }

  Future<EscenaEvo> escena(int numero) => _escena(numero, '$numero');

  Future<EscenaEvo> posaEscena(EscenaEvo e) =>
      _escena(e.numero, '${e.numero}|${e.nom}|${e.durada}|${e.transicio}');

  Future<EscenaEvo> _escena(int numero, String cos) async {
    final forma = RegExp('^$numero\\|([^|]*)\\|(\\d+)\\|(\\d+)\$');
    final m = forma.firstMatch(
      await _cua.demana(84, cos, esLaMeva: forma.hasMatch),
    )!;
    return EscenaEvo(
      numero: numero,
      nom: m[1]!,
      durada: int.parse(m[2]!),
      transicio: int.parse(m[3]!),
    );
  }

  /// Atura el cicle i ensenya l'escena al pessebre.
  Future<void> mostraEscena(int numero) =>
      _cua.demana(85, '$numero', esLaMeva: (r) => r == '$numero');

  // ---- V88: què fa el pessebre i cicle ----

  static final _cicle = RegExp(
    r'^([0-3])\|(\d+)\|(\d+)\|(\d+)\|(\d+)\|([0-3])\|(\d+)\|(\d+)$',
  );

  Future<EstatCicle> cicle() => _ordreCicle('?');

  /// Des del principi, o continua si és en pausa.
  Future<EstatCicle> engega() => _ordreCicle('1');
  Future<EstatCicle> pausa() => _ordreCicle('2');
  Future<EstatCicle> atura() => _ordreCicle('0');

  /// Surt de configurar i fa el que hi ha desat.
  Future<EstatCicle> fesElDesat() => _ordreCicle('desat');

  /// Tria i desa què ha de fer. Els dos cicles no engeguen res; l'escena fixa
  /// atura el cicle i l'ensenya.
  Future<EstatCicle> tria(QueHaDeFer que, [int escena = 0]) => _ordreCicle(
    'final|${que.index}${que == QueHaDeFer.escenaFixa ? '|$escena' : ''}',
  );

  /// Repetir-ne una no canvia res: es poden reintentar.
  Future<EstatCicle> _ordreCicle(String cos) async {
    final m = _cicle.firstMatch(
      await _cua.demana(88, cos, esLaMeva: _cicle.hasMatch),
    )!;
    final [marxa, fase, tFase, tCicle, total, desat, fixa, configurant] = [
      for (var i = 1; i <= 8; i++) int.parse(m[i]!),
    ];
    return EstatCicle(
      marxa: MarxaCicle.values[marxa],
      fase: fase,
      tempsFase: tFase,
      tempsCicle: tCicle,
      total: total,
      desat: QueHaDeFer.values[desat],
      escenaFixa: fixa,
      configurant: configurant,
    );
  }

  /// L'última escena que s'ha ensenyat.
  Future<int> escenaVista() => _numero(_vEscena);

  // ---- V00 a V59: números, com a la v2 ----

  static const _vCanco = 0, _vEscena = 9, _vVolum = 16;
  static const _vCanals = 40, _vReset = 41, _vResetSegur = 42, _vPantalla = 50;
  static final _decimal = RegExp(r'^-?\d+\.\d+$');

  Future<int> _numero(int index) async => double.parse(
    await _cua.demana(index, '?', esLaMeva: _decimal.hasMatch),
  ).round();

  /// Escriure'n un no té resposta: es demana tot seguit, en el mateix enviament,
  /// per saber que ha arribat.
  Future<void> _posaNumero(int index, int valor) async {
    final v = 'V${'$index'.padLeft(2, '0')}';
    await _cua.demana(
      index,
      '$valor\$!$v=?',
      esLaMeva: (r) => _decimal.hasMatch(r) && double.parse(r).round() == valor,
    );
  }

  // ---- V77: sons i canals programats ----

  static final _so = RegExp(r'^(\d+)\|(\d+)\|(\d+)\|(\d+)\|(\d+)$');

  Future<SoProgramat> so(int numero) => _unSo(numero, '$numero');

  Future<SoProgramat> posaSo(SoProgramat s) => _unSo(
    s.numero,
    '${s.numero}|${s.moment}|${s.durada}|${s.pista}|${s.canal}|${s.valor}',
  );

  Future<SoProgramat> _unSo(int numero, String cos) async {
    final m = _so.firstMatch(
      await _cua.demana(77, cos, esLaMeva: _so.hasMatch),
    )!;
    final [moment, durada, pista, canal, valor] = [
      for (var i = 1; i <= 5; i++) int.parse(m[i]!),
    ];
    return SoProgramat(
      numero: numero,
      moment: moment,
      durada: durada,
      pista: pista,
      canal: canal,
      valor: valor,
    );
  }

  // ---- V87: prova d'un element ----

  /// Fa pampallugues i torna quanta estona. No es reintenta: si es perdés la
  /// resposta, el llum tornaria a començar quan ja no s'espera.
  Future<Duration> prova(IdElement id) async {
    final forma = RegExp('^${id.dispositiu}\\|${id.element}\\|(\\d+)\$');
    final r = await _cua.demana(
      87,
      '${id.dispositiu}|${id.element}',
      esLaMeva: forma.hasMatch,
      reintenta: false,
    );
    return Duration(milliseconds: int.parse(forma.firstMatch(r)![1]!) * 100);
  }

  // ---- V89: una escena de cop ----

  /// Els elements de [d] que van després del número [desDe], fins on caben en
  /// un tros. [segueix] és d'on cal continuar, o 0 si ja són tots.
  Future<({int segueix, Map<IdElement, (ValorsElement, Transicio)> elements})>
  trosEscena(DispositiuEvo d, int escena, int desDe) async {
    final forma = RegExp(
      '^$escena\\|${d.numero}\\|$desDe\\|(\\d+)\\|(\\d+)\\|(.*)\$',
    );
    final r = await _cua.demana(
      89,
      '$escena|${d.numero}|$desDe',
      esLaMeva: (r) {
        final m = forma.firstMatch(r);
        // Si s'ha perdut un paquet pel camí, la llargada no quadra.
        return m != null && '${m[3]!.length}' == m[2];
      },
    );
    final m = forma.firstMatch(r)!;
    final elements = <IdElement, (ValorsElement, Transicio)>{};
    for (final text in m[3]!.split('|').where((t) => t.isNotEmpty)) {
      final [numero, valors, transicio] = text.split(':');
      final id = (dispositiu: d.numero, element: int.parse(numero));
      final e = d.elements.where((e) => e.id == id).firstOrNull;
      final v = _numeros(valors), t = _numeros(transicio);
      // Si no té la forma que toca, l'element ha canviat: es queda sense llegir.
      if (e == null ||
          v.length != e.atributs.length + (e.intensitatVirtual ? 1 : 0)) {
        continue;
      }
      elements[id] = (
        ValorsElement(
          List.unmodifiable(v.take(e.atributs.length)),
          e.intensitatVirtual ? v.last : null,
        ),
        Transicio(Corba.values.firstWhere((c) => c.codi == t[0]), t[1], t[2]),
      );
    }
    return (segueix: int.parse(m[1]!), elements: elements);
  }

  static List<int> _numeros(String text) =>
      text.isEmpty ? const [] : text.split(',').map(int.parse).toList();
}
