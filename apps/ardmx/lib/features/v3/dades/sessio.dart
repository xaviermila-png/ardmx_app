import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/bluetooth/bluetooth_connection_service.dart';
import '../../../core/bluetooth/bluetooth_connection_state.dart';
import '../comunicacio/client_evo.dart';
import '../comunicacio/connexio_rapida.dart';
import '../comunicacio/cua_missatges.dart';
import '../comunicacio/enllac_bluetooth.dart';
import '../comunicacio/errors.dart';
import '../comunicacio/ultim_valor.dart';
import '../comu/textos.dart';
import 'copia.dart';
import 'model.dart';

enum FaseSessio {
  /// Encara s'està llegint l'EVO.
  llegint,

  /// Es pot treballar. Encara pot faltar alguna escena per llegir.
  aPunt,

  /// Connectat, però no s'ha pogut llegir.
  error,

  /// S'ha tallat la connexió: no es pot canviar res fins que torni.
  tallada,
}

class SessioEvo {
  const SessioEvo({
    this.fase = FaseSessio.llegint,
    this.progres,
    this.error,
    this.estat = const EstatEvo(),
    this.escena = 1,
    this.pendents = const {},
    this.transicionsPendents = const {},
    this.feina,
    this.cicle = const EstatCicle(),
    this.escenesPendents = const {},
    this.volum = 0,
    this.canco = 0,
    this.reiniciant = false,
  });

  final FaseSessio fase;

  /// De 0 a 1; null mentre encara no se sap quant hi ha per llegir.
  final double? progres;
  final ErrorComunicacio? error;

  /// El que l'EVO diu que té.
  final EstatEvo estat;

  /// L'escena que es veu, o l'última que s'ha vist si el cicle està en marxa.
  final int escena;

  /// El que l'usuari està movent i l'EVO encara no ha confirmat.
  final Map<IdEstat, CanviValors> pendents;
  final Map<IdEstat, Transicio> transicionsPendents;

  /// El canvi que s'està fent (vegeu [ControlSessio.fesFeina]), per dir-ho.
  final String? feina;

  /// Què feia el pessebre l'última vegada que s'ha preguntat (V88). Només està
  /// al dia mentre algú el vigila: vegeu VigilaCicle.
  final EstatCicle cicle;

  /// Durades que l'usuari està canviant i l'EVO encara no ha confirmat.
  final Map<int, EscenaEvo> escenesPendents;

  /// El que l'usuari ha demanat, encara que l'EVO no ho hagi confirmat.
  final int volum;

  /// 0: cap.
  final int canco;

  /// La connexió s'ha tallat perquè l'EVO es reinicia amb un nom nou.
  final bool reiniciant;

  bool get potCanviar => fase == FaseSessio.aPunt && feina == null;

  /// Per pintar: el que té l'EVO amb els controls que s'estan movent a sobre.
  ValorsElement? valors(IdEstat id) {
    final v = estat.valors[id];
    final canvi = pendents[id];
    return v == null || canvi == null ? v : v.amb(canvi);
  }

  Transicio? transicio(IdEstat id) =>
      transicionsPendents[id] ?? estat.transicions[id];

  EscenaEvo? escenaEvo(int numero) =>
      escenesPendents[numero] ?? estat.escenes[numero];

  /// Per ensenyar-ne el nom encara que no s'hagi llegit.
  String nomEscena(int numero) =>
      estat.escenes[numero]?.nomVisible ?? 'Escena $numero';
  String etiquetaEscena(int numero) =>
      estat.escenes[numero]?.etiqueta ?? 'Escena $numero';

  /// Escena, transició, escena... de tot el cicle. Buida si encara en falta
  /// alguna per llegir.
  List<int> get durades {
    final totes = <int>[];
    for (var s = 1; s <= estat.nombreEscenes; s++) {
      final e = escenaEvo(s);
      if (e == null) return const [];
      totes.addAll([e.durada, e.transicio]);
    }
    return totes;
  }

  SessioEvo amb({
    FaseSessio? fase,
    double? progres,
    EstatEvo? estat,
    int? escena,
    Map<IdEstat, CanviValors>? pendents,
    Map<IdEstat, Transicio>? transicionsPendents,
    String? Function()? feina,
    EstatCicle? cicle,
    Map<int, EscenaEvo>? escenesPendents,
    int? volum,
    int? canco,
  }) => SessioEvo(
    fase: fase ?? this.fase,
    progres: progres ?? this.progres,
    error: error,
    estat: estat ?? this.estat,
    escena: escena ?? this.escena,
    pendents: pendents ?? this.pendents,
    transicionsPendents: transicionsPendents ?? this.transicionsPendents,
    feina: feina == null ? this.feina : feina(),
    cicle: cicle ?? this.cicle,
    escenesPendents: escenesPendents ?? this.escenesPendents,
    volum: volum ?? this.volum,
    canco: canco ?? this.canco,
    reiniciant: reiniciant,
  );
}

final cuaEvoProvider = Provider.autoDispose<CuaMissatges>((ref) {
  final cua = CuaMissatges(ref.watch(enllacEvoProvider));
  ref.onDispose(cua.tanca);
  return cua;
});

final sessioEvoProvider =
    NotifierProvider.autoDispose<ControlSessio, SessioEvo>(ControlSessio.new);

/// L'EVO és qui mana: aquí només hi ha una còpia del que ha contestat.
class ControlSessio extends Notifier<SessioEvo> {
  late CuaMissatges _cua;
  late ClientEvo _client;
  late ConnexioRapida _rapida;
  late UltimValor<IdEstat, CanviValors> _lliscants;
  late UltimValor<IdEstat, Transicio> _transicions;
  late UltimValor<int, EscenaEvo> _durades;
  late UltimValor<void, int> _volum;

  /// Una lectura nova, o un tall, fa que la que hi havia ja no compti.
  int _lectura = 0;

  bool _reiniciant = false;

  /// Escenes que s'han de llegir abans que les altres.
  final _primeres = <int>[];

  @override
  SessioEvo build() {
    _cua = ref.watch(cuaEvoProvider);
    _client = ClientEvo(_cua);
    _rapida = ref.watch(connexioRapidaProvider);
    _lliscants = UltimValor(
      envia: _enviaValors,
      ajunta: (vell, nou) => {...vell, ...nou},
    );
    _transicions = UltimValor(envia: _enviaTransicio, ajunta: (_, nou) => nou);
    _durades = UltimValor(envia: _enviaDurades, ajunta: (_, nou) => nou);
    _volum = UltimValor(
      envia: (_, v) => _client.posaVolum(v),
      ajunta: (_, nou) => nou,
    );
    _reiniciant = false;
    ref.listen(bluetoothConnectionServiceProvider, (abans, ara) {
      if (abans?.status == BluetoothConnectionStatus.connected &&
          ara.status != BluetoothConnectionStatus.connected) {
        _lectura++;
        state = SessioEvo(
          fase: FaseSessio.tallada,
          estat: state.estat,
          escena: state.escena,
          cicle: state.cicle,
          reiniciant: _reiniciant,
        );
        _reiniciant = false;
        _cua.talla();
      }
    });
    ref.onDispose(() => _lectura++);
    return const SessioEvo();
  }

  EstatEvo get estatEvo => state.estat;
  int get escenaVista => state.escena;

  /// Llegeix el que té l'EVO. Es crida en entrar i en tornar a connectar, quan
  /// ja s'ha comprovat el PIN. Acaba quan té els dispositius, els elements i
  /// l'escena que es veu; la resta es llegeix per darrere.
  Future<void> llegeixTot() async {
    final lectura = ++_lectura;
    _primeres.clear();
    state = const SessioEvo();
    final deixaRapida = _rapida.demana();
    try {
      await _llegeixBase(lectura);
      await _omple(lectura, nomes: state.escena);
      if (lectura != _lectura) return;
      state = state.amb(fase: FaseSessio.aPunt);
      unawaited(_ompleResta(lectura));
    } on ErrorComunicacio catch (e) {
      _haFallat(lectura, e);
    } finally {
      deixaRapida();
    }
  }

  void _haFallat(int lectura, ErrorComunicacio e) {
    if (lectura != _lectura) return;
    _lectura++;
    state = SessioEvo(fase: FaseSessio.error, error: e, estat: state.estat);
  }

  Future<void> _llegeixBase(int lectura) async {
    final pessebre = await _client.pessebre();
    final nombre = await _client.nombreEscenes();
    final escena = await _client.escenaVista();
    final cicle = await _client.cicle();
    final volum = await _client.volum();
    final canco = await _client.canco();
    final numeros = await _client.numerosDispositius();
    final dispositius = <DispositiuEvo>[];
    for (final (i, n) in numeros.indexed) {
      final d = await _client.dispositiuSencer(n);
      if (d != null) dispositius.add(d);
      if (lectura != _lectura) return;
      state = SessioEvo(progres: (i + 1) / (numeros.length * 2));
    }
    if (lectura != _lectura) return;
    state = state.amb(
      escena: escena >= 1 && escena <= nombre.nombre ? escena : 1,
      estat: EstatEvo(
        pessebre: pessebre,
        nombreEscenes: nombre.nombre,
        maxEscenes: nombre.maxim,
      ).amb(dispositius: dispositius),
      volum: volum,
      canco: canco,
    );
    _posaCicle(cicle);
  }

  /// Fa passar una escena al davant de les que falten per llegir. La pantalla
  /// ha de mirar [EstatEvo.escenaLlegida].
  void llegeixPrimer(int escena) => _primeres
    ..remove(escena)
    ..insert(0, escena);

  /// Llegeix el que falti de les escenes actives, o [nomes] d'una.
  Future<void> _omple(int lectura, {int? nomes}) async {
    while (lectura == _lectura) {
      final falta = _queFalta(nomes);
      if (falta == null) return;
      final (escena, d) = falta;
      if (d != null) {
        await _llegeixValors(lectura, d, escena);
      } else {
        final e = await _client.escena(escena);
        if (lectura != _lectura) return;
        state = state.amb(
          estat: state.estat.amb(escenes: {...state.estat.escenes, escena: e}),
        );
      }
      if (lectura == _lectura && state.fase == FaseSessio.llegint) {
        final tots = state.estat.dispositius;
        final fets = tots.where(
          (d) => state.estat.dispositiuLlegit(d, state.escena),
        );
        state = state.amb(
          progres: tots.isEmpty ? 1 : .5 + fets.length / tots.length / 2,
        );
      }
    }
  }

  Future<void> _ompleResta(int lectura) async {
    final deixaRapida = _rapida.demana();
    try {
      await _omple(lectura);
    } on ErrorComunicacio catch (e) {
      _haFallat(lectura, e);
    } finally {
      deixaRapida();
    }
  }

  /// L'escena i, si no és el nom i les durades, el dispositiu que falta.
  (int, DispositiuEvo?)? _queFalta(int? nomes) {
    final e = state.estat;
    final ordre = nomes != null
        ? [nomes]
        : [..._primeres, for (var s = 1; s <= e.nombreEscenes; s++) s];
    for (final s in ordre) {
      if (s < 1 || s > e.nombreEscenes) continue;
      if (!e.escenes.containsKey(s)) return (s, null);
      for (final d in e.dispositius) {
        if (!e.dispositiuLlegit(d, s)) return (s, d);
      }
    }
    return null;
  }

  Future<void> _llegeixValors(int lectura, DispositiuEvo d, int escena) async {
    var desDe = 0;
    do {
      final tros = await _client.trosEscena(d, escena, desDe);
      if (lectura != _lectura) return;
      // De seguida: si algú mou un control mentre arriben els trossos, la seva
      // resposta ve després i és la bona.
      _posaLlegits(escena, tros.elements);
      desDe = tros.segueix;
    } while (desDe != 0);
    // Si no, no s'acabaria mai de llegir.
    if (!state.estat.dispositiuLlegit(d, escena)) {
      throw const ErrorEvo(89, 'element');
    }
  }

  void _posaLlegits(
    int escena,
    Map<IdElement, (ValorsElement, Transicio)> llegits,
  ) {
    state = state.amb(
      estat: state.estat.amb(
        valors: {
          ...state.estat.valors,
          for (final MapEntry(key: id, value: (v, _)) in llegits.entries)
            (element: id, escena: escena): v,
        },
        transicions: {
          ...state.estat.transicions,
          for (final MapEntry(key: id, value: (_, t)) in llegits.entries)
            (element: id, escena: escena): t,
        },
      ),
    );
  }

  /// Un canvi que necessita més d'un missatge i toca el dispositiu
  /// [dispositiu]. Mentre dura no es pot canviar res més. Vagi bé o malament,
  /// es torna a llegir el dispositiu: la pantalla ensenya el que hi ha de debò.
  Future<void> fesFeina(
    String text,
    int dispositiu,
    Future<void> Function(ClientEvo client) feina,
  ) => _fesFeina(text, feina, () async {
    final d = await _client.dispositiuSencer(dispositiu);
    return (SessioEvo s) => s.amb(estat: s.estat.ambDispositiu(dispositiu, d));
  });

  /// Com [fesFeina], però per canviar el nombre d'escenes i el que hi ha a
  /// les escenes [tocades].
  Future<void> fesFeinaEscenes(
    String text,
    Set<int> tocades,
    Future<void> Function(ClientEvo client) feina,
  ) => _fesFeina(text, feina, () async {
    final nombre = (await _client.nombreEscenes()).nombre;
    final vista = await _client.escenaVista();
    final escena = vista >= 1 && vista <= nombre ? vista : 1;
    final cicle = await _client.cicle();
    llegeixPrimer(escena);
    return (SessioEvo s) => s.amb(
      estat: s.estat.ambNombreEscenes(nombre, tocades),
      escena: escena,
      cicle: cicle,
    );
  });

  /// [rellegeix] torna com queda l'estat amb el que ha llegit.
  Future<void> _fesFeina(
    String text,
    Future<void> Function(ClientEvo client) feina,
    Future<SessioEvo Function(SessioEvo)> Function() rellegeix,
  ) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    state = state.amb(feina: () => text);
    await acabaCanvis();
    if (state.fase != FaseSessio.aPunt) throw const ConnexioTallada();
    // La lectura per darrere continuarà en acabar.
    final lectura = ++_lectura;
    final deixaRapida = _rapida.demana();
    ErrorComunicacio? error;
    try {
      try {
        await feina(_client);
      } on ErrorComunicacio catch (e) {
        error = e;
      }
      if (lectura != _lectura) throw const ConnexioTallada();
      final posa = await rellegeix();
      if (lectura != _lectura) throw const ConnexioTallada();
      state = posa(state).amb(feina: () => null);
      unawaited(_ompleResta(lectura));
    } on ErrorComunicacio catch (e) {
      _haFallat(lectura, e);
      rethrow;
    } finally {
      deixaRapida();
    }
    if (error != null) throw error;
  }

  /// Canvia només el nom. Si l'element ja no hi és, no fa res: un nom a mig
  /// escriure no l'ha de tornar a crear.
  Future<void> posaNomElement(IdElement id, String nom) async {
    // En sortir de les pantalles v3 encara hi pot haver un nom per desar.
    if (!ref.mounted) return;
    if (!state.potCanviar) throw const ConnexioTallada();
    final e = state.estat.element(id);
    if (e == null) return;
    final nou = await _client.posaElement(
      ElementEvo(id: id, nom: nom, atributs: e.atributs),
    );
    if (!ref.mounted) return;
    final d = state.estat.dispositiu(id.dispositiu);
    if (d == null || state.estat.element(id) == null) return;
    state = state.amb(
      estat: state.estat.amb(
        dispositius: [
          for (final x in state.estat.dispositius)
            x == d
                ? d.ambElements([
                    for (final e in d.elements) e.id == id ? nou : e,
                  ])
                : x,
        ],
      ),
    );
  }

  // ---- Escenes ----

  /// Espera que l'EVO tingui l'últim valor de tots els controls.
  Future<void> acabaCanvis() async {
    await _lliscants.acaba();
    await _transicions.acaba();
    await _durades.acaba();
    await _volum.acaba();
  }

  /// Atura el cicle i ensenya l'escena al pessebre.
  Future<void> mostraEscena(int escena) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    await acabaCanvis();
    await _client.mostraEscena(escena);
    if (!ref.mounted || state.fase != FaseSessio.aPunt) return;
    llegeixPrimer(escena);
    _configurada = escena;
    state = state.amb(
      escena: escena,
      cicle: state.cicle.ambConfigurant(escena),
    );
  }

  int _configurada = 1;

  /// Deixa el pessebre aturat en l'escena que es veu.
  Future<void> comencaAConfigurar() async =>
      mostraEscena((await llegeixCicle()).escenaAra);

  /// Després de provar el cicle, a l'escena on era.
  Future<void> tornaAConfigurar() => mostraEscena(
    _configurada <= state.estat.nombreEscenes ? _configurada : 1,
  );

  // ---- Què fa el pessebre (V88) ----

  Future<EstatCicle> llegeixCicle() => _cicle(_client.cicle);
  Future<EstatCicle> engega() => _cicle(_client.engega, canvia: true);
  Future<EstatCicle> pausa() => _cicle(_client.pausa, canvia: true);
  Future<EstatCicle> atura() => _cicle(_client.atura, canvia: true);
  Future<EstatCicle> fesElDesat() => _cicle(_client.fesElDesat, canvia: true);

  /// Tria què ha de fer el pessebre, i ho comença a fer. L'EVO ho desa.
  Future<void> triaQueFa(QueHaDeFer que, [int escena = 0]) async {
    final c = await _cicle(() => _client.tria(que, escena), canvia: true);
    // Triar un cicle no l'engega ni acaba de configurar.
    if (que == QueHaDeFer.automatic || c.configurant > 0) {
      await fesElDesat();
    } else if (que == QueHaDeFer.polsador && c.girant) {
      // L'EVO acabaria la volta: que s'aturi i esperi el polsador.
      await atura();
    }
  }

  Future<EstatCicle> _cicle(
    Future<EstatCicle> Function() demana, {
    bool canvia = false,
  }) async {
    if (canvia) {
      if (!state.potCanviar) throw const ConnexioTallada();
      await acabaCanvis();
    }
    final lectura = _lectura;
    final c = await demana();
    if (ref.mounted && lectura == _lectura) _posaCicle(c);
    return c;
  }

  void _posaCicle(EstatCicle c) {
    // Mentre el cicle va, es recorda l'última escena que s'ha mirat.
    final escena = c.girant || c.escena > state.estat.nombreEscenes
        ? state.escena
        : c.escena;
    if (escena != state.escena) llegeixPrimer(escena);
    if (c.configurant > 0) _configurada = escena;
    state = state.amb(cicle: c, escena: escena);
  }

  /// Canvia quant dura una escena i la seva transició. Es pot cridar a cada toc
  /// d'un botó, com [posaValors].
  Future<void> posaDurades(EscenaEvo e) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    state = state.amb(escenesPendents: {...state.escenesPendents, e.numero: e});
    final lectura = _lectura;
    try {
      await _durades.posa(e.numero, e);
    } finally {
      if (ref.mounted && lectura == _lectura) {
        state = state.amb(
          escenesPendents: {...state.escenesPendents}..remove(e.numero),
        );
      }
    }
  }

  Future<void> _enviaDurades(int numero, EscenaEvo e) async {
    if (state.fase != FaseSessio.aPunt) throw const ConnexioTallada();
    final lectura = _lectura;
    final nova = await _client.posaEscena(e);
    if (!ref.mounted || lectura != _lectura) return;
    state = state.amb(
      estat: state.estat.amb(escenes: {...state.estat.escenes, numero: nova}),
    );
  }

  // ---- Paràmetres ----

  /// Es pot cridar a cada moviment del control.
  Future<void> posaVolum(int volum) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    state = state.amb(volum: volum);
    final lectura = _lectura;
    try {
      await _volum.posa(null, volum);
    } on ErrorComunicacio {
      if (ref.mounted && lectura == _lectura && !_volum.teRes) {
        state = state.amb(volum: await _client.volum());
      }
      rethrow;
    }
  }

  Future<void> posaCanco(int canco) => _parametre(() async {
    await _client.posaCanco(canco);
    if (ref.mounted) state = state.amb(canco: canco);
  });

  Future<void> posaPessebre(String nom) => _parametre(() async {
    final nou = await _client.posaPessebre(nom);
    if (ref.mounted) state = state.amb(estat: state.estat.amb(pessebre: nou));
  });

  /// El que només es mira a la pantalla de Paràmetres.
  Future<({String descripcio, String nomBluetooth, String pin})>
  parametres() async => (
    descripcio: await _client.descripcio(),
    nomBluetooth: await _client.nomBluetooth(),
    pin: await _client.pin(),
  );

  Future<void> posaDescripcio(String text) =>
      _parametre(() => _client.posaDescripcio(text));
  Future<void> posaPin(String pin) => _parametre(() => _client.posaPin(pin));
  Future<void> treuPin() => _parametre(_client.treuPin);

  /// L'EVO es reinicia, i s'ha de tornar a connectar.
  Future<void> posaNomBluetooth(String nom) => _parametre(() async {
    // L'EVO desa els canvis al cap de mig segon: que no se'n perdi cap.
    await Future<void>.delayed(const Duration(seconds: 1));
    _reiniciant = true;
    try {
      await _client.posaNomBluetooth(nom);
    } on ConnexioTallada {
      return;
    } on ErrorComunicacio {
      _reiniciant = false;
      rethrow;
    }
    // El mòbil trigaria uns segons a adonar-se que ja no hi és.
    if (state.fase == FaseSessio.aPunt) {
      await ref.read(bluetoothConnectionServiceProvider.notifier).disconnect();
    }
  });

  Future<void> reset() async {
    await _parametre(_client.reset);
    if (ref.mounted && state.fase == FaseSessio.aPunt) await llegeixTot();
  }

  // ---- Exportar i importar ----

  /// Ho llegeix tot de l'EVO, també les escenes que no es fan servir. No hi
  /// canvia res.
  Future<CopiaEvo> exporta() async {
    late CopiaEvo copia;
    await _fesFeina(
      TextosV3.exportant,
      (client) async =>
          copia = await CopiaEvo.delEvo(client, _progres(TextosV3.exportant)),
      () async =>
          (SessioEvo s) => s,
    );
    return copia;
  }

  /// Canvia tot el que hi ha a l'EVO per [copia], i ho rellegeix per comprovar
  /// que ha quedat igual. Si falla a mitges, s'ha de repetir.
  Future<void> importa(CopiaEvo copia) async {
    try {
      await _fesFeina(
        TextosV3.important,
        (client) async {
          await copia.alEvo(client, _progres(TextosV3.important));
          final ara = await CopiaEvo.delEvo(
            client,
            _progres(TextosV3.comprovant),
          );
          if (!copia.igual(ara)) throw const ImportacioDiferent();
        },
        () async =>
            (SessioEvo s) => s,
      );
    } finally {
      // Vagi bé o malament, la pantalla ha d'ensenyar el que hi ha de debò.
      if (ref.mounted && state.fase == FaseSessio.aPunt) await llegeixTot();
    }
  }

  void Function(double) _progres(String text) {
    return (p) {
      // Si s'ha tallat, ja no hi ha cap feina.
      if (!ref.mounted || state.feina == null) return;
      state = state.amb(feina: () => '$text ${(p * 20).floor() * 5} %');
    };
  }

  /// Mentre dura no es pot canviar res més.
  Future<void> _parametre(Future<void> Function() feina) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    state = state.amb(feina: () => TextosV3.desant);
    try {
      await acabaCanvis();
      await feina();
    } finally {
      if (ref.mounted) state = state.amb(feina: () => null);
    }
  }

  Future<void> posaNomEscena(int escena, String nom) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    await acabaCanvis();
    final vella = state.estat.escenes[escena];
    if (vella == null) return;
    final nova = await _client.posaEscena(vella.ambNom(nom));
    if (!ref.mounted || !state.estat.escenes.containsKey(escena)) return;
    state = state.amb(
      estat: state.estat.amb(escenes: {...state.estat.escenes, escena: nova}),
    );
  }

  /// Una escena que ara no es fa servir té alguna cosa per recuperar: un nom o
  /// un llum encès.
  Future<bool> teContingut(int escena) async {
    if ((await _client.escena(escena)).nom.isNotEmpty) return true;
    for (final d in state.estat.dispositius) {
      var desDe = 0;
      do {
        final tros = await _client.trosEscena(d, escena, desDe);
        for (final MapEntry(key: id, value: (v, _)) in tros.elements.entries) {
          final e = state.estat.element(id);
          if (e != null && e.llum(v.finals(e)) > 0) return true;
        }
        desDe = tros.segueix;
      } while (desDe != 0);
    }
    return false;
  }

  /// Fa pampallugues perquè es vegi quin llum és. Torna quanta estona.
  Future<Duration> prova(IdElement id) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    return _client.prova(id);
  }

  /// Canvia valors d'un element en una escena. Es pot cridar a cada moviment
  /// d'un control: la pantalla ho ensenya de seguida i a l'EVO hi va un
  /// missatge cada vegada. Si l'EVO no l'accepta, falla i la pantalla torna al
  /// valor que té l'EVO.
  Future<void> posaValors(IdEstat id, CanviValors canvi) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    state = state.amb(
      pendents: {
        ...state.pendents,
        id: {...?state.pendents[id], ...canvi},
      },
    );
    final lectura = _lectura;
    try {
      await _lliscants.posa(id, canvi);
    } finally {
      if (lectura == _lectura && state.pendents.containsKey(id)) {
        state = state.amb(pendents: {...state.pendents}..remove(id));
      }
    }
  }

  Future<void> _enviaValors(IdEstat id, CanviValors canvi) async {
    // Un valor que esperava torn quan s'ha tallat la connexió no s'ha d'enviar
    // més tard, quan torni.
    if (state.fase != FaseSessio.aPunt) throw const ConnexioTallada();
    final lectura = _lectura;
    final element = state.estat.element(id.element);
    final dispositiu = state.estat.dispositiu(id.element.dispositiu);
    if (element == null || dispositiu == null) {
      throw const ErrorEvo(82, 'element');
    }
    final valors = await _client.posaValors(
      element,
      id.escena,
      dispositiu.adreca,
      canvi,
    );
    if (lectura != _lectura) return;
    state = state.amb(
      estat: state.estat.amb(valors: {...state.estat.valors, id: valors}),
    );
  }

  /// Com [posaValors]: es pot cridar a cada moviment d'un control.
  Future<void> posaTransicio(IdEstat id, Transicio transicio) async {
    if (!state.potCanviar) throw const ConnexioTallada();
    state = state.amb(
      transicionsPendents: {...state.transicionsPendents, id: transicio},
    );
    final lectura = _lectura;
    try {
      await _transicions.posa(id, transicio);
    } finally {
      if (lectura == _lectura && state.transicionsPendents.containsKey(id)) {
        state = state.amb(
          transicionsPendents: {...state.transicionsPendents}..remove(id),
        );
      }
    }
  }

  Future<void> _enviaTransicio(IdEstat id, Transicio transicio) async {
    if (state.fase != FaseSessio.aPunt) throw const ConnexioTallada();
    final lectura = _lectura;
    final t = await _client.posaTransicio(id.element, id.escena, transicio);
    if (lectura != _lectura) return;
    state = state.amb(
      estat: state.estat.amb(transicions: {...state.estat.transicions, id: t}),
    );
  }
}
