import '../dades/model.dart';
import 'cua_missatges.dart';

/// Els missatges V79 a V85 del firmware v3, amb tipus. Cada mètode torna el que
/// l'EVO diu que ha quedat desat, no el que s'ha demanat.
class ClientEvo {
  const ClientEvo(this._cua);

  final CuaMissatges _cua;

  static final _llista = RegExp(r'^(\d+(,\d+)*)?$');
  static final _atribut = RegExp(r'^([IRGBWEX]):(\d+)$');

  Future<String> pessebre() => _cua.demana(68, '?', esLaMeva: (_) => true);

  // ---- V80: dispositius ----

  Future<List<int>> numerosDispositius() async =>
      _numeros(await _cua.demana(80, '?', esLaMeva: _llista.hasMatch));

  /// Sense els elements. null si no existeix.
  Future<DispositiuEvo?> dispositiu(int n) => _dispositiu(n, '$n');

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

  static List<int> _numeros(String text) =>
      text.isEmpty ? const [] : text.split(',').map(int.parse).toList();
}
