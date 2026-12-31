import 'dart:async';
import 'dart:convert';

import '../comunicacio/enllac.dart';
import '../dades/corbes.dart';
import '../dades/model.dart';

/// Què ha passat en prémer el polsador.
enum Polsador { engega, configurant, jaVa, noManual }

class _Dispositiu {
  _Dispositiu(this.adreca, this.canals, this.model, this.nom);
  factory _Dispositiu.llegeix(List<dynamic> d) =>
      _Dispositiu(d[0] as int, d[1] as int, d[2] as String, d[3] as String);

  List<Object> desa() => [adreca, canals, model, nom];
  int adreca, canals;
  String model, nom;
}

class _Canal {
  _Canal() {
    buida();
  }
  late List<int> color, intensitat;
  late List<List<int>> transicions; // [corba, inici, fi]
  int dispositiu = 0, element = 0;
  String atribut = '', nom = '';

  List<Object> desa() => [
    color,
    intensitat,
    transicions,
    dispositiu,
    element,
    atribut,
    nom,
  ];

  void llegeix(List<dynamic> d) {
    color = List<int>.from(d[0] as List);
    intensitat = List<int>.from(d[1] as List);
    transicions = [for (final t in d[2] as List) List<int>.from(t as List)];
    dispositiu = d[3] as int;
    element = d[4] as int;
    atribut = d[5] as String;
    nom = d[6] as String;
  }

  void buida() {
    color = List.filled(8, 0);
    intensitat = List.filled(8, 255);
    transicions = List.generate(8, (_) => [0, 0, 100]);
    lliure();
    nom = '';
  }

  void lliure() {
    dispositiu = element = 0;
    atribut = '';
  }

  int fin(int s) => (color[s] * intensitat[s] + 127) ~/ 255;
}

/// Un EVO v3 que contesta i calcula el DMX com el firmware (vegeu
/// firmware_test.dart, que ho compara amb el firmware de debò). El fan servir
/// les proves i l'EVO de prova de l'app. [identitat] permet fer-lo passar per un
/// altre model.
///
/// El temps el dona [rellotge], en microsegons; si no se'n posa cap, no passa.
class EvoSimulat implements EnllacEvo {
  EvoSimulat({this.pin = '', this.identitat, this.rellotge = _aturat});

  static int _aturat() => 0;

  int Function() rellotge;

  String pin;
  String? identitat;
  bool autenticat = false;

  /// Bytes per paquet cap a l'app: 20 és el pitjor cas.
  int mida = 20;
  Duration retard = Duration.zero;

  /// Trames que han arribat, sense `!` ni `$`.
  final List<String> rebudes = [];

  /// Quantes respostes s'han de perdre, o fer arribar tard.
  int perd = 0;
  int tard = 0;
  Duration tardanca = Duration.zero;

  /// La primera resposta a aquesta trama arribarà sense un dels paquets.
  String? perdPaquet;

  /// Es crida abans de contestar cada trama. Serveix per tallar a mitges.
  void Function(String trama)? enRebre;

  /// Respostes que falten per enviar, i el màxim que n'hi ha hagut alhora.
  int enCurs = 0, maximEnCurs = 0;

  final _sortida = StreamController<List<int>>.broadcast();
  Future<void> _ordre = Future.value();
  String _trama = '';

  @override
  Stream<List<int>> get entrada => _sortida.stream;

  @override
  Future<void> envia(List<int> bytes) async => rep(utf8.decode(bytes));

  /// Peticions de connexió ràpida (true) o normal (false).
  final List<bool> rapida = [];
  bool negaRapida = false;

  @override
  Future<void> posaRapida(bool rapida) async {
    this.rapida.add(rapida);
    if (negaRapida) throw StateError('No concedida');
  }

  void rep(String text) {
    for (final c in text.split('')) {
      if (c == '!') {
        _trama = '';
      } else if (c == r'$') {
        rebudes.add(_trama);
        enRebre?.call(_trama);
        volta();
        final r = respon(_trama);
        if (r != null) _contesta(r);
        _trama = '';
      } else {
        _trama += c;
      }
    }
  }

  void _contesta(String r) {
    if (perd > 0) {
      perd--;
      return;
    }
    var espera = retard;
    if (tard > 0) {
      tard--;
      espera = tardanca;
    }
    enCurs++;
    if (enCurs > maximEnCurs) maximEnCurs = enCurs;
    // En ordre: una resposta tardana endarrereix les següents.
    _ordre = _ordre.then((_) async {
      await Future<void>.delayed(espera);
      final b = utf8.encode(r);
      final malmesa = perdPaquet != null && r.startsWith('!${perdPaquet!}');
      if (malmesa) perdPaquet = null;
      for (var i = 0; i < b.length; i += mida) {
        final fi = i + mida < b.length ? i + mida : b.length;
        if (malmesa && i == mida) continue;
        if (!_sortida.isClosed) _sortida.add(b.sublist(i, fi));
      }
      enCurs--;
    });
  }

  Future<void> tanca() => _sortida.close();

  // ---- El firmware ----

  final _d = <int, _Dispositiu>{};
  final _c = List.generate(512, (_) => _Canal());
  int _numeroCanals = 102;
  int _escenes = 4;
  int escenaVista = 1;
  final _durades = List.filled(16, 50);
  final _noms = List.filled(8, '');
  String pessebre = '', descripcio = '', nomBluetooth = 'ARDMXEVO_V3';

  /// Vegades que s'ha reiniciat pel nom Bluetooth, i que s'ha fet un reset.
  int reinicis = 0, resets = 0;

  /// Com ho fa sonar de debò: la cançó només s'atén amb Paràmetres obert.
  int canco = 0;

  static int _enter(String t, [int xifres = 3]) =>
      RegExp('^[0-9]{1,$xifres}\$').hasMatch(t) ? int.parse(t) : -1;

  static String _net(String t, int maxim) {
    var b = utf8.encode(t.replaceAll(RegExp(r'[!$|]'), ''));
    if (b.length > maxim) {
      var tall = maxim;
      while (tall > 0 && (b[tall] & 0xC0) == 0x80) {
        tall--;
      }
      b = b.sublist(0, tall);
    }
    return utf8.decode(b);
  }

  /// La resposta sencera a una trama sense `!` ni `$`, o null.
  String? respon(String trama) {
    final m = RegExp(r'^V(\d+)=(.*)$').firstMatch(trama);
    if (m == null) return null;
    final v = int.parse(m[1]!);
    final x = m[2]!;
    if (pin.isNotEmpty && !autenticat && ![64, 73, 75].contains(v)) return null;
    if (v < 60) return _numero(v, x);
    final r = _respon(v, x);
    return r == null ? null : '!V${v.toString().padLeft(2, '0')}=$r\$';
  }

  /// V11, el que fa ara: 1 automàtic, 2 polsador, 3-6 escena 1-4 fixa, 7 des de
  /// l'app. V10: la fase del cicle, o 0.
  int mode = 7, fase = 0;

  /// L'escena que es veu quan el cicle no va.
  int _mostrada = 1;

  /// El que hi ha desat, i farà en donar-li corrent: com [mode], i 8-11 escena
  /// 5-8 fixa.
  int desat = 7;
  bool configurant = false, pausa = false;

  // ---- El temps ----

  /// Microsegons: quan ha començat la fase, quant fa, i quan s'ha posat en pausa.
  int _iniciFase = 0, _tempsFase = 0, _iniciPausa = 0;

  int _duradaFase() => _durades[fase - 1] * 100000;

  /// Dècimes de segon.
  int get tempsFase => fase == 0
      ? 0
      : (_tempsFase < _duradaFase() ? _tempsFase : _duradaFase()) ~/ 100000;
  set tempsFase(int decimes) {
    _tempsFase = decimes * 100000;
    _iniciFase = rellotge() - _tempsFase;
  }

  /// Hi ha una app connectada. Vegeu vigilaConfiguracio().
  bool get connectat => _connectat;
  set connectat(bool si) {
    volta();
    _connectat = si;
    if (!si) autenticat = false;
  }

  bool _connectat = true;
  int _darrerAmbApp = 0;
  static const _abandonada = 5 * 60 * 1000000;

  /// Una volta de loop(): fa avançar el cicle fins ara i calcula el DMX.
  void volta() {
    final ara = rellotge();
    if (!configurant || _connectat) {
      _darrerAmbApp = ara;
    } else if (ara - _darrerAmbApp >= _abandonada) {
      _fesElDesat();
    }
    if (fase > 0 && !pausa) _avanca(ara);
    _enviaDmx(ara);
  }

  void _avanca(int ara) {
    _tempsFase = ara - _iniciFase;
    while (_tempsFase >= _duradaFase()) {
      if (fase >= _escenes * 2) {
        mode == 2 ? _atura() : _posaEnMarxa();
        return;
      }
      _iniciFase += _duradaFase();
      fase++;
      _tempsFase = ara - _iniciFase;
    }
    _refrescaTot();
  }

  /// L'últim valor calculat de cada canal. Com al firmware, només canvia quan
  /// avança el cicle, quan es mostra una escena o quan s'edita aquell canal.
  final _actual = List.filled(maxCanals, 0);

  void _refrescaTot() {
    for (var i = 0; i < _numeroCanals; i++) {
      _actual[i] = _valor(i);
    }
  }

  void _mostra(int escena) {
    _mostrada = escena;
    _refrescaTot();
  }

  /// Fa visible un canvi de dades d'una escena, o de totes. Vegeu
  /// mostraCanalsCanviats() i RecuperarValorsCanals().
  void _refresca(Iterable<int> canals, [int? escena]) {
    final fixa = mode >= 3 && mode <= 6;
    if (escena == null || fixa || escena == escenaVista || fase > 0) {
      canals.forEach(_envia);
    }
    _recupera();
  }

  void _recupera() => [0, 1, 2].forEach(_envia);

  void _envia(int i) => _actual[i] = fase > 0 || mode >= 3 && mode <= 6
      ? _valor(i)
      : _c[i].fin(escenaVista - 1);

  /// El valor que toca ara a un canal, sense comptar «Prova».
  int _valor(int i) {
    final c = _c[i];
    if (fase == 0) return c.fin(_mostrada - 1);
    final s = (fase - 1) ~/ 2;
    if (fase.isOdd || _escenes == 1) return c.fin(s);
    final durada = _duradaFase();
    final [corba, inici, fi] = c.transicions[s];
    return interpola(
      c.fin(s),
      c.fin((s + 1) % _escenes),
      _tempsFase >= durada
          ? progresComplet
          : _tempsFase * progresComplet ~/ durada,
      Transicio(Corba.values[corba], inici, fi),
    );
  }

  /// El que surt pel DMX: un valor per canal.
  final _dmx = List.filled(maxCanals, 0);

  void _enviaDmx(int ara) {
    for (var i = 0; i < _numeroCanals; i++) {
      _dmx[i] = _actual[i];
    }
    if (provant == null) return;
    final mitjos = (ara ~/ 1000 - _iniciProva) ~/ 500;
    if (mitjos >= 6) {
      provant = null;
      return;
    }
    final ences = mitjos.isEven == _provaPrimerEnces;
    for (final (i, a) in _canalsProva) {
      if (a != 'X') _dmx[i] = ences && a != 'E' ? 255 : 0;
    }
  }

  /// Els valors DMX dels canals de [primer] a [ultim], comptant des de l'1.
  List<int> dmx(int primer, int ultim) => _dmx.sublist(primer - 1, ultim);

  /// Els aparells que té, per ordre d'adreça.
  List<DispositiuEvo> get aparells => [
    for (final MapEntry(key: n, value: d)
        in _d.entries.toList()
          ..sort((a, b) => a.value.adreca.compareTo(b.value.adreca)))
      DispositiuEvo(
        numero: n,
        adreca: d.adreca,
        canals: d.canals,
        model: d.model,
        nom: d.nom,
      ).ambElements([
        for (var e = 1; e <= 255; e++)
          if (_canals(n, e) case final el when el.isNotEmpty)
            ElementEvo(
              id: (dispositiu: n, element: e),
              nom: _c[el.first].nom,
              atributs: [
                for (final i in el) Atribut(_c[i].atribut, i - d.adreca + 2),
              ],
            ),
      ]),
  ];

  /// El que surt pel DMX als canals d'un element, en el seu ordre.
  List<int> dmxDe(DispositiuEvo d, ElementEvo e) => [
    for (final a in e.atributs) _dmx[d.adreca + a.canal - 2],
  ];

  /// Com qui prem el botó un moment. Només fa res en Manual.
  Polsador premPolsador() {
    volta();
    if (configurant) return Polsador.configurant;
    if (mode != 2) return Polsador.noManual;
    if (fase > 0) return Polsador.jaVa;
    _posaEnMarxa();
    volta();
    return Polsador.engega;
  }

  /// Com si li tornés el corrent.
  void reinicia() {
    configurant = autenticat = false;
    provant = null;
    _v.removeWhere((v, _) => v != 16);
    _atura();
    if (_fixa > 0) {
      _mostraFixa();
    } else if (desat == 1 && _escenes == 1) {
      _mostraEscena1(3);
    } else {
      _mostraEscena1(desat);
      if (desat == 1) _posaEnMarxa();
    }
    volta();
  }

  /// El que un EVO té desat a la memòria.
  Map<String, Object> desa() => {
    'pin': pin,
    'canals': _numeroCanals,
    'escenes': _escenes,
    'durades': _durades,
    'nomsEscena': _noms,
    'pessebre': pessebre,
    'descripcio': descripcio,
    'nomBluetooth': nomBluetooth,
    'canco': canco,
    'volum': _v[16] ?? 20,
    'desat': desat,
    'sons': _sons,
    'dispositius': {
      for (final MapEntry(:key, :value) in _d.entries) '$key': value.desa(),
    },
    'valors': [for (var i = 0; i < maxCanals; i++) _c[i].desa()],
  };

  /// Un EVO que s'engega amb el que hi havia desat amb [desa].
  void carrega(Map<String, dynamic> d) {
    pin = d['pin'] as String;
    _numeroCanals = d['canals'] as int;
    _escenes = d['escenes'] as int;
    _durades.setAll(0, List<int>.from(d['durades'] as List));
    _noms.setAll(0, List<String>.from(d['nomsEscena'] as List));
    pessebre = d['pessebre'] as String;
    descripcio = d['descripcio'] as String;
    nomBluetooth = d['nomBluetooth'] as String;
    canco = d['canco'] as int;
    _v[16] = (d['volum'] as num).toDouble();
    desat = d['desat'] as int;
    for (final (i, s) in (d['sons'] as List? ?? const []).indexed) {
      _sons[i] = List<int>.from(s as List);
    }
    _d.clear();
    for (final MapEntry(:key, :value)
        in (d['dispositius'] as Map<String, dynamic>).entries) {
      _d[int.parse(key)] = _Dispositiu.llegeix(value as List);
    }
    for (final (i, c) in (d['valors'] as List).indexed) {
      _c[i].llegeix(c as List);
    }
    reinicia();
  }

  final _v = <int, double>{16: 20};

  /// Els sons i canals programats (V77). Es desen, però no fan res.
  final _sons = List.generate(maxSons, (_) => List.filled(5, 0));

  String _v77(List<String> c) {
    final i = (int.tryParse(c[0]) ?? 0).clamp(0, maxSons - 1);
    if (c.length > 1) {
      final s = [
        for (final (k, maxim) in const [65535, 65535, 255, 510, 255].indexed)
          (int.tryParse(c.elementAtOrNull(k + 1) ?? '') ?? 0).clamp(0, maxim),
      ];
      _sons[i] = s[2] == 0 && s[3] == 0 ? List.filled(5, 0) : s;
    }
    return _sons[i].join('|');
  }

  String? _numero(int v, String x) {
    if (x == '?') {
      final n = switch (v) {
        9 => escenaVista,
        10 => fase,
        11 => mode,
        0 => canco,
        40 => _numeroCanals,
        _ => _v[v] ?? 0,
      };
      return '!V${v.toString().padLeft(2, '0')}=${n.toStringAsFixed(2)}\$';
    }
    _v[v] = double.tryParse(x) ?? 0;
    // Vegeu ConfiguracioParametres().
    if (mode == 7 && _v[50] == 4) {
      if (v == 0) canco = _v[0]!.round();
      if (v == 40) _posaCanals(_v[40]!.round().clamp(1, maxCanals));
      if (_v[41] == 1 && _v[42] == 1) _reset();
    }
    if (v == 11 && _v[v] != mode) {
      _atura();
      mode = desat = _v[v]!.round();
      configurant = false;
      if (mode == 1) _posaEnMarxa();
      if (mode >= 3 && mode <= 6) _mostra(mode - 2);
    }
    if (mode == 7 && _v[50] == 1) {
      final va = _v[12] == 1;
      if (va && fase == 0) _posaEnMarxa();
      if (!va) fase = 0;
      if (va) configurant = false;
    }
    return null;
  }

  void _posaCanals(int demanats) {
    var n = demanats;
    for (final d in _d.values) {
      if (d.adreca + d.canals - 1 > n) n = d.adreca + d.canals - 1;
    }
    if (n == _numeroCanals) return;
    _numeroCanals = n;
    escenaVista = 1;
    _mostra(1);
  }

  void _reset() {
    resets++;
    provant = null;
    _d.clear();
    for (final c in _c) {
      c.buida();
    }
    _numeroCanals = 102;
    _escenes = 4;
    _durades.fillRange(0, 16, 50);
    _noms.fillRange(0, 8, '');
    pessebre = descripcio = '';
    for (var i = 0; i < maxSons; i++) {
      _sons[i] = List.filled(5, 0);
    }
    canco = 0;
    _v
      ..[16] = 20
      ..[41] = 0
      ..[42] = 0;
    if (_fixa > 4) desat = 3;
    if (configurant) escenaVista = 1;
    _mostra(1);
  }

  void _atura() {
    fase = _tempsFase = 0;
    _mostra(1);
    pausa = false;
    _v[12] = _v[13] = 0;
  }

  void _posaEnMarxa() {
    fase = 1;
    _tempsFase = 0;
    _iniciFase = rellotge();
    pausa = false;
    _refrescaTot();
  }

  int get _fixa => desat >= 3 && desat <= 6
      ? desat - 2
      : desat >= 8
      ? desat - 3
      : 0;
  int get _final => desat <= 2
      ? desat
      : _fixa > 0
      ? 3
      : 0;

  void _mostraEscena1(int mode) {
    this.mode = mode;
    configurant = false;
    escenaVista = 1;
    _mostra(1);
    _recupera();
  }

  void _mostraFixa() {
    mode = _fixa <= 4 ? _fixa + 2 : 7;
    configurant = false;
    escenaVista = _fixa <= 4 ? 1 : _fixa;
    _mostra(_fixa);
    _recupera();
  }

  void _engega() {
    if (fase > 0) {
      if (pausa) _iniciFase += rellotge() - _iniciPausa;
      pausa = false;
      return;
    }
    if (_final == 0) desat = 1;
    mode = _final == 2 ? 2 : 1;
    configurant = false;
    _posaEnMarxa();
  }

  void _tria(int nou) {
    final abans = _final;
    desat = nou;
    if (fase > 0) {
      if (mode == nou) return;
      mode = nou;
      configurant = false;
    } else if (abans != nou && !configurant) {
      _mostraEscena1(nou == 2 ? 2 : 7);
    }
  }

  void _fesElDesat() {
    final que = _final;
    if (!configurant) {
      if (que == 1 || que == 2 ? fase > 0 || mode == 2 : fase == 0) {
        if (pausa) _engega();
        return;
      }
      _atura();
    }
    if (que == 3) {
      _mostraFixa();
    } else if (que == 1 && _escenes > 1) {
      _engega();
    } else {
      _mostraEscena1(
        que == 1
            ? 3
            : que == 2
            ? 2
            : 7,
      );
    }
  }

  String _v88(String x) {
    switch (x) {
      case '?':
        break;
      case '0':
        if (fase > 0) {
          _atura();
          _final == 3 ? _mostraFixa() : _mostraEscena1(_final == 2 ? 2 : 7);
        }
      case '2':
        if (fase > 0 && !pausa) {
          pausa = true;
          _iniciPausa = rellotge();
        }
      case 'desat':
        _fesElDesat();
      case '1' || 'final|1' || 'final|2':
        if (_escenes < 2) return 'ERROR|escenes';
        x == '1' ? _engega() : _tria(int.parse(x.substring(6)));
      case _ when x.startsWith('final|3|'):
        final e = _enter(x.substring(8));
        if (e < 1 || e > _escenes) return 'ERROR|escena';
        if (_fixa != e || fase > 0 || configurant) {
          desat = e <= 4 ? e + 2 : e + 3;
          _atura();
          _mostraFixa();
        }
      default:
        return 'ERROR|ordre';
    }
    final marxa = fase > 0
        ? (pausa ? 2 : 1)
        : mode == 2
        ? 3
        : 0;
    final cicle = _durades
        .take(fase > 0 ? fase - 1 : 0)
        .fold(0, (a, b) => a + b);
    return '$marxa|$fase|$tempsFase|${cicle + tempsFase}|${_cicle(_escenes)}'
        '|$_final|$_fixa|${configurant ? escenaVista : 0}';
  }

  void _posaEscenes(int nombre) {
    if (nombre == _escenes) return;
    if (_fixa > nombre) desat = 3;
    final segueix = nombre > 1 && nombre < _escenes && fase > 0;
    _escenes = nombre;
    escenaVista = 1;
    if (segueix) {
      if (fase > nombre * 2) {
        final enPausa = pausa;
        _posaEnMarxa();
        pausa = enPausa;
        _iniciPausa = _iniciFase;
      }
      _recupera();
      return;
    }
    _atura();
    if (_final == 3 && mode != 1 && !configurant) {
      _mostraFixa();
    } else if (mode == 1) {
      nombre == 1 ? mode = 3 : _posaEnMarxa();
    }
  }

  String? _respon(int v, String x) {
    final c = x.split('|');
    if ((v >= 80 && v <= 84 || v == 87 || v == 89) && c.length > 20) {
      return 'ERROR|${_massa(v)}';
    }
    switch (v) {
      case 64:
        return identitat ??
            '{"tipus":"ARDMX_EVO","firmware":"3.2.0","num_canals_max":510,'
                '"pin":${pin.isNotEmpty},"escenes_max":8,"dispositius_max":32}';
      case 63:
        if (x != '?') {
          nomBluetooth = x;
          reinicis++;
          reinicia();
        }
        return nomBluetooth;
      case 69:
        if (x != '?') descripcio = _net(x, 384);
        return descripcio;
      case 74:
        pin = x;
        autenticat = false;
        return 'OK';
      case 75:
        pin = '';
        return 'OK';
      case 76:
        return pin;
      case 68:
        if (x != '?') pessebre = _net(x, 96);
        return pessebre;
      case 73:
        autenticat = pin.isNotEmpty && x == pin;
        return autenticat ? 'OK' : 'ERROR';
      case 77:
        return _v77(c);
      case 79:
        return _v79(c);
      case 80:
        return x == '?' ? (_d.keys.toList()..sort()).join(',') : _v80(c);
      case 81:
        return _v81(c);
      case 82:
        return _v82(c);
      case 83:
        return _v83(c);
      case 84:
        return x == '?' ? '0|$_escenes|8' : _v84(c);
      case 85:
        final e = _enter(x);
        if (e < 1 || e > _escenes) return 'ERROR|escena';
        escenaVista = e;
        mode = 7;
        configurant = true;
        _atura();
        _mostra(e);
        _recupera();
        return '$e';
      case 88:
        return _v88(x);
      case 87:
        return _v87(x, c);
      case 89:
        return _v89(c);
    }
    return null;
  }

  static String _massa(int v) => switch (v) {
    83 || 87 || 89 => 'camps',
    84 => 'escena',
    _ => 'dispositiu',
  };

  String _v79(List<String> c) {
    if (c.length < 3 || c.length > 18) return 'ERROR|camps';
    final n = c.length - 2, canal = _enter(c[0]), escena = _enter(c[1]);
    if (canal < 1 || canal + n - 1 > _numeroCanals) return 'ERROR|canal';
    if (escena < 1 || escena > 8) return 'ERROR|escena';
    final vals = c.skip(2).map(_enter).toList();
    if (vals.any((v) => v < 0 || v > 255)) return 'ERROR|valor';
    final canals = [for (var k = 0; k < n; k++) canal - 1 + k];
    _posaFinals(canals, vals, escena - 1);
    _refresca(canals, escena);
    return '$canal|$escena|${canals.map((i) => _c[i].fin(escena - 1)).join('|')}';
  }

  static bool _color(String a) => 'RGBW'.contains(a);

  List<int> _canals(int n, int e) {
    final d = _d[n];
    return [
      if (d != null)
        for (var i = d.adreca - 1; i < d.adreca - 1 + d.canals; i++)
          if (_c[i].dispositiu == n && _c[i].element == e) i,
    ];
  }

  static bool _virtual(Iterable<String> a) =>
      a.contains('R') && a.contains('G') && a.contains('B') && !a.contains('I');

  bool _esVirtual(List<int> canals) =>
      _virtual(canals.map((i) => _c[i].atribut));

  void _separa(List<int> canals, List<int> finals, int s) {
    var maxim = 0;
    for (final (k, i) in canals.indexed) {
      if (_color(_c[i].atribut) && finals[k] > maxim) maxim = finals[k];
    }
    for (final (k, i) in canals.indexed) {
      if (!_color(_c[i].atribut)) continue;
      _c[i].intensitat[s] = maxim;
      if (maxim > 0) {
        _c[i].color[s] = (finals[k] * 255 + maxim ~/ 2) ~/ maxim;
      }
    }
  }

  void _posaFinals(List<int> canals, List<int> finals, int s) {
    for (final (k, i) in canals.indexed) {
      final el = _canals(_c[i].dispositiu, _c[i].element);
      if (_c[i].dispositiu == 0 || !_color(_c[i].atribut) || !_esVirtual(el)) {
        _c[i].color[s] = finals[k];
        _c[i].intensitat[s] = 255;
        continue;
      }
      var canvia = false;
      final f = [
        for (final j in el)
          () {
            final m = canals.indexOf(j);
            final vell = _c[j].fin(s);
            if (m < 0 || !_color(_c[j].atribut) || vell == finals[m]) {
              return vell;
            }
            canvia = true;
            return finals[m];
          }(),
      ];
      if (canvia) _separa(el, f, s);
    }
  }

  String _dispositiu(int n) {
    final d = _d[n];
    return d == null
        ? '$n|0'
        : '$n|${d.adreca}|${d.canals}|${d.model}|${d.nom}';
  }

  static Iterable<int> _bloc(int primer, int quants) =>
      Iterable.generate(quants, (i) => primer + i);

  void _buida(int primer, int quants) {
    for (var i = primer; i < primer + quants; i++) {
      _c[i].buida();
    }
  }

  String _v80(List<String> c) {
    final n = _enter(c[0]);
    if (n < 1 || n > 32) return 'ERROR|dispositiu';
    if (c.length == 1) return _dispositiu(n);
    final adreca = _enter(c[1]);
    final d = _d[n];
    if (c.length == 2 && adreca == 0) {
      if (d != null) {
        _acabaProva(n);
        _buida(d.adreca - 1, d.canals);
        _refresca(_bloc(d.adreca - 1, d.canals));
      }
      _d.remove(n);
      return _dispositiu(n);
    }
    final canals = c.length == 5 ? _enter(c[2]) : -1;
    if (adreca < 1 || canals < 1 || adreca + canals - 1 > 510) {
      return 'ERROR|canals';
    }
    for (var o = 1; o <= 32; o++) {
      final x = _d[o];
      if (o == n || x == null) continue;
      if (adreca <= x.adreca + x.canals - 1 &&
          x.adreca <= adreca + canals - 1) {
        return 'ERROR|trepitja|$o';
      }
    }
    _acabaProva(n);
    if (d != null) {
      final vell = d.adreca - 1, nou = adreca - 1;
      if (canals < d.canals) {
        for (var e = 1; e <= 255; e++) {
          final el = _canals(n, e);
          final queden = el.where((i) => i < vell + canals).toList();
          if (queden.length == el.length) continue;
          _defineix(n, e, [
            for (final i in queden) (i, _c[i].atribut),
          ], _c[el.first].nom);
        }
        _buida(vell + canals, d.canals - canals);
        _refresca(_bloc(vell + canals, d.canals - canals));
      }
      final comuns = canals < d.canals ? canals : d.canals;
      if (nou != vell) {
        final bloc = _c.sublist(vell, vell + comuns);
        for (var i = 0; i < comuns; i++) {
          _c[vell + i] = _Canal();
        }
        for (var i = 0; i < comuns; i++) {
          _c[nou + i] = bloc[i];
        }
        _refresca(_bloc(vell, comuns));
      }
    }
    _d[n] = _Dispositiu(adreca, canals, _net(c[3], 32), _net(c[4], 24));
    for (final x in _d.values) {
      if (x.adreca + x.canals - 1 > _numeroCanals) {
        _numeroCanals = x.adreca + x.canals - 1;
      }
    }
    _refresca(_bloc(adreca - 1, canals));
    return _dispositiu(n);
  }

  String _element(int n, int e) {
    final el = _canals(n, e);
    if (el.isEmpty) return '$n|$e|';
    final base = _d[n]!.adreca - 2;
    return '$n|$e|${_c[el.first].nom}'
        '${el.map((i) => '|${_c[i].atribut}:${i - base}').join()}';
  }

  static (String, int)? _atribut(String t) {
    if (t.length < 3 || t[1] != ':') return null;
    final n = _enter(t.substring(2));
    return 'IRGBWEX'.contains(t[0]) && n >= 0 ? (t[0], n) : null;
  }

  String _v81(List<String> c) {
    final n = _enter(c[0]);
    final d = _d[n];
    if (d == null) return 'ERROR|dispositiu';
    if (c.length == 1) {
      return '$n|${[for (var e = 1; e <= 255; e++)
        if (_canals(n, e).isNotEmpty) e].join(',')}';
    }
    final e = _enter(c[1]);
    if (e < 1 || e > 255) return 'ERROR|element';
    if (c.length == 2) return _element(n, e);
    final nous = <(String, int)>[];
    for (final t in c.skip(3)) {
      final a = _atribut(t);
      if (a == null) return 'ERROR|atribut';
      if (a.$2 < 1 || a.$2 > d.canals) return 'ERROR|canal';
      if (nous.any((x) => x.$2 == a.$2 || (x.$1 == a.$1 && a.$1 != 'X'))) {
        return 'ERROR|repetit';
      }
      final g = _c[d.adreca + a.$2 - 2];
      if (g.dispositiu != 0 && g.element != e) {
        return 'ERROR|ocupat|${g.element}';
      }
      nous.add(a);
    }
    _defineix(n, e, [
      for (final a in nous) (d.adreca + a.$2 - 2, a.$1),
    ], _net(c[2], 15));
    return _element(n, e);
  }

  void _defineix(int n, int e, List<(int, String)> nous, String nom) {
    _acabaProva(n, e);
    final vell = _canals(n, e);
    nous = [...nous]..sort((a, b) => a.$1.compareTo(b.$1));
    for (final i in [...vell, ...nous.map((x) => x.$1)]) {
      _c[i].nom = '';
    }
    if (nous.isNotEmpty) _c[nous.first.$1].nom = nom;
    if (vell.length == nous.length &&
        nous.indexed.every(
          (x) => vell[x.$1] == x.$2.$1 && _c[x.$2.$1].atribut == x.$2.$2,
        )) {
      return;
    }

    final eraVirtual = _esVirtual(vell);
    final colorVell = <String, List<int>>{}, finalVell = <String, List<int>>{};
    var intensitatVella = List.filled(8, 0);
    if (eraVirtual) {
      for (final i in vell.where((i) => _color(_c[i].atribut))) {
        colorVell[_c[i].atribut] = [..._c[i].color];
        finalVell[_c[i].atribut] = [for (var s = 0; s < 8; s++) _c[i].fin(s)];
        intensitatVella = [..._c[i].intensitat];
      }
    }
    final origen = vell.isNotEmpty ? vell.first : nous.firstOrNull?.$1;
    final tr = origen == null
        ? const <List<int>>[]
        : [
            for (final t in _c[origen].transicions) [...t],
          ];

    for (final i in {...vell, ...nous.map((x) => x.$1)}) {
      _c[i].lliure();
      for (var s = 0; s < 8; s++) {
        _c[i].color[s] = _c[i].fin(s);
        _c[i].intensitat[s] = 255;
      }
    }
    for (final (i, a) in nous) {
      _c[i]
        ..dispositiu = n
        ..element = e
        ..atribut = a
        ..transicions = [
          for (final t in tr) [...t],
        ];
    }
    if (!_virtual(nous.map((x) => x.$2))) return;

    for (var s = 0; s < 8; s++) {
      final finals = [for (final (i, _) in nous) _c[i].fin(s)];
      var mateixos = eraVirtual;
      for (final (k, (i, a)) in nous.indexed) {
        if (!_color(a)) continue;
        if (finals[k] != (finalVell[a]?[s] ?? 0)) mateixos = false;
        _c[i].color[s] = colorVell[a]?[s] ?? (a == 'W' ? 0 : 255);
        _c[i].intensitat[s] = intensitatVella[s];
      }
      if (!mateixos) _separa([for (final x in nous) x.$1], finals, s);
    }
  }

  String? _falta(int n, int e) {
    if (!_d.containsKey(n)) return 'ERROR|dispositiu';
    return e < 1 || e > 255 || _canals(n, e).isEmpty ? 'ERROR|element' : null;
  }

  String _v82(List<String> c) {
    if (c.length < 3) return 'ERROR|dispositiu';
    final n = _enter(c[0]), e = _enter(c[1]), escena = _enter(c[2]);
    final falta = _falta(n, e);
    if (falta != null) return falta;
    if (escena < 1 || escena > 8) return 'ERROR|escena';
    final s = escena - 1, el = _canals(n, e), virt = _esVirtual(el);
    final canvis = <(int, int)>[];
    for (final t in c.skip(3)) {
      final a = _atribut(t);
      if (a == null || a.$2 > 255) return 'ERROR|atribut';
      final i = virt && a.$1 == 'I'
          ? -1
          : el.where((i) => _c[i].atribut == a.$1).firstOrNull;
      if (i == null) return 'ERROR|atribut';
      canvis.add((i, a.$2));
    }
    for (final (i, v) in canvis) {
      if (i >= 0) {
        _c[i].color[s] = v;
      } else {
        for (final j in el.where((j) => _color(_c[j].atribut))) {
          _c[j].intensitat[s] = v;
        }
      }
    }
    if (canvis.isNotEmpty) _refresca(el, escena);
    return '$n|$e|$escena${el.map((i) => '|${_c[i].atribut}:${_c[i].color[s]}').join()}'
        '${virt ? '|I:${_c[el.lastWhere((i) => _color(_c[i].atribut))].intensitat[s]}' : ''}';
  }

  String _v83(List<String> c) {
    if (c.length != 3 && c.length != 6) return 'ERROR|camps';
    final n = _enter(c[0]), e = _enter(c[1]), t = _enter(c[2]);
    final falta = _falta(n, e);
    if (falta != null) return falta;
    if (t < 1 || t > 8) return 'ERROR|transicio';
    final el = _canals(n, e);
    if (c.length == 6) {
      final corba = _enter(c[3]), inici = _enter(c[4]), fi = _enter(c[5]);
      if (corba < 0 || corba > 3) return 'ERROR|corba';
      if (inici < 0 || fi > 100 || inici > fi || (corba == 1 && inici != fi)) {
        return 'ERROR|percentatge';
      }
      for (final i in el) {
        _c[i].transicions[t - 1] = [corba, inici, fi];
      }
      if (fase > 0) el.forEach(_envia);
    }
    return '$n|$e|$t|${_c[el.first].transicions[t - 1].join('|')}';
  }

  /// L'element que fa pampallugues, o null.
  (int, int)? provant;
  List<(int, String)> _canalsProva = const [];
  int _iniciProva = 0;
  bool _provaPrimerEnces = true;

  void _acabaProva(int n, [int? e]) {
    if (provant?.$1 == n && (e == null || provant?.$2 == e)) provant = null;
  }

  /// La llum que fa ara un element, 0-255, amb prova o sense.
  int _llumQueEsVeu(List<int> canals) {
    int? color, intensitat;
    int mesAlt(int? a, int b) => a == null || b > a ? b : a;
    for (final i in canals) {
      if (_c[i].atribut == 'I') intensitat = mesAlt(intensitat, _dmx[i]);
      if (_color(_c[i].atribut)) color = mesAlt(color, _dmx[i]);
    }
    if (color == null) return intensitat ?? 0;
    return intensitat == null ? color : color * intensitat ~/ 255;
  }

  String _v87(String x, List<String> c) {
    if (x == '0') {
      provant = null;
      return '0';
    }
    if (c.length != 2) return 'ERROR|camps';
    final n = _enter(c[0]), e = _enter(c[1]);
    final falta = _falta(n, e);
    if (falta != null) return falta;
    if (_canals(n, e).every((i) => 'EX'.contains(_c[i].atribut))) {
      return 'ERROR|atribut';
    }
    final el = _canals(n, e);
    provant = (n, e);
    _canalsProva = [for (final i in el) (i, _c[i].atribut)];
    _provaPrimerEnces = _llumQueEsVeu(el) < 128;
    _iniciProva = rellotge() ~/ 1000;
    return '$n|$e|30';
  }

  String _v89(List<String> c) {
    final quants = c.length == 3;
    final escena = quants ? _enter(c[0]) : -1, n = quants ? _enter(c[1]) : -1;
    final des = quants ? _enter(c[2]) : -1;
    if (des < 0 || des > 255) return 'ERROR|camps';
    if (escena < 1 || escena > 8) return 'ERROR|escena';
    if (!_d.containsKey(n)) return 'ERROR|dispositiu';
    final s = escena - 1;
    var elements = '';
    var ultim = des, segueix = 0;
    for (var e = des + 1; e <= 255; e++) {
      final el = _canals(n, e);
      if (el.isEmpty) continue;
      final valors = [
        for (final i in el) _c[i].color[s],
        if (_esVirtual(el))
          _c[el.lastWhere((i) => _color(_c[i].atribut))].intensitat[s],
      ];
      final text =
          '${elements.isEmpty ? '' : '|'}$e:${valors.join(',')}'
          ':${_c[el.first].transicions[s].join(',')}';
      if (elements.length + text.length > 240 - 23) {
        segueix = ultim;
        break;
      }
      elements += text;
      ultim = e;
    }
    return '$escena|$n|$des|$segueix|${elements.length}|$elements';
  }

  int _cicle(int escenes) =>
      _durades.take(escenes * 2).fold(0, (a, b) => a + b);

  bool _massaLlarg(int ds) => ds > 42000 && ds > _cicle(_escenes);

  String _v84(List<String> c) {
    final e = _enter(c[0]);
    if (e < 0 || e > 8) return 'ERROR|escena';
    if (e == 0) {
      if (c.length > 2) return 'ERROR|camps';
      if (c.length == 2) {
        final nombre = _enter(c[1]);
        if (nombre < 1 || nombre > 8) return 'ERROR|nombre';
        if (nombre != _escenes && _massaLlarg(_cicle(nombre))) {
          return 'ERROR|cicle';
        }
        _posaEscenes(nombre);
      }
      return '0|$_escenes|8';
    }
    final f = (e - 1) * 2;
    if (c.length != 1) {
      if (c.length != 4) return 'ERROR|camps';
      final durada = _enter(c[2], 5), transicio = _enter(c[3], 5);
      if (durada < 1 || transicio < 1 || durada > 65535 || transicio > 65535) {
        return 'ERROR|durada';
      }
      final activa = e <= _escenes;
      final total =
          (activa ? _cicle(_escenes) - _durades[f] - _durades[f + 1] : 0) +
          durada +
          transicio;
      if (activa ? _massaLlarg(total) : total > 42000) return 'ERROR|cicle';
      _durades[f] = durada;
      _durades[f + 1] = transicio;
      // Si la fase d'ara ja passa del temps nou, s'acaba ara.
      if (fase > 0 && _tempsFase > _duradaFase()) {
        _tempsFase = _duradaFase();
        _iniciFase = (pausa ? _iniciPausa : rellotge()) - _tempsFase;
      }
      _noms[e - 1] = _net(c[1], 24);
    }
    return '$e|${_noms[e - 1]}|${_durades[f]}|${_durades[f + 1]}';
  }
}
