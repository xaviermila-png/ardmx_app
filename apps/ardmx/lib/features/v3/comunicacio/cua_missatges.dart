import 'dart:async';
import 'dart:convert';

import 'enllac.dart';
import 'errors.dart';
import 'trames.dart';

/// Un missatge cada vegada: s'envia, s'espera la seva resposta i després va el
/// següent. La cua de l'EVO és de 8 trossos i el que no hi cap es perd sense
/// avisar.
///
/// Els missatges de V79 a V85, V88 i V89 es poden repetir sense canviar el resultat,
/// i per això es poden reintentar. V87 no: tornaria a començar la prova.
class CuaMissatges {
  CuaMissatges(
    this._enllac, {
    this.limit = const Duration(seconds: 3),
    this.reintents = 2,
  }) {
    _subscripcio = _enllac.entrada.listen((bytes) {
      for (final trama in _lector.afegeix(bytes)) {
        _espera?.call(trama);
      }
    });
  }

  final EnllacEvo _enllac;
  final Duration limit;
  final int reintents;

  final _lector = LectorTrames();
  late final StreamSubscription<List<int>> _subscripcio;

  Future<void> _cua = Future.value();
  void Function(Trama)? _espera;
  Completer<void> _tall = Completer()..future.ignore();

  /// Algun missatge s'ha quedat sense resposta, i encara podria arribar.
  /// `ERROR|motiu` no diu de quin missatge és, i semblaria del següent.
  bool _potArribarTard = false;

  /// Envia `!V[index]=[cos]$` i torna el text de la resposta. [esLaMeva] ha de
  /// comprovar que la resposta és d'aquest missatge (dispositiu, element,
  /// escena...) i que està sencera.
  ///
  /// Falla amb [ErrorEvo], [SenseResposta] o [ConnexioTallada].
  Future<String> demana(
    int index,
    String cos, {
    required bool Function(String resposta) esLaMeva,
    bool reintenta = true,
  }) {
    final tall = _tall;
    final feina = _cua.then(
      (_) => _demana(tall, index, cos, esLaMeva, reintenta ? reintents : 0),
    );
    _cua = feina.then((_) {}, onError: (_) {});
    return feina;
  }

  /// La connexió s'ha tallat: tot el que estava pendent falla ara mateix.
  void talla() {
    final vell = _tall;
    _tall = Completer()..future.ignore();
    _potArribarTard = false;
    vell.completeError(const ConnexioTallada());
  }

  void tanca() {
    talla();
    _subscripcio.cancel();
  }

  Future<String> _demana(
    Completer<void> tall,
    int index,
    String cos,
    bool Function(String) esLaMeva,
    int reintents,
  ) async {
    for (var intent = 0; intent <= reintents; intent++) {
      if (_potArribarTard) await _buida(tall);
      final resposta = await _unIntent(
        tall,
        index,
        cos,
        (r) => r == 'ERROR' || r.startsWith('ERROR|') || esLaMeva(r),
      );
      if (resposta == null) continue;
      if (resposta == 'ERROR' || resposta.startsWith('ERROR|')) {
        final camps = resposta.split('|');
        throw ErrorEvo(
          index,
          camps.length > 1 ? camps[1] : '',
          camps.length > 2 ? camps[2] : null,
        );
      }
      return resposta;
    }
    throw const SenseResposta();
  }

  /// Espera la resposta d'una consulta coneguda. L'EVO contesta en ordre: quan
  /// arriba, tot el d'abans ja ha arribat.
  Future<void> _buida(Completer<void> tall) async {
    for (var intent = 0; intent <= reintents; intent++) {
      if (await _unIntent(tall, 64, '?', (_) => true) != null) {
        _potArribarTard = false;
        return;
      }
    }
    throw const SenseResposta();
  }

  /// null si s'acaba el temps.
  Future<String?> _unIntent(
    Completer<void> tall,
    int index,
    String cos,
    bool Function(String) serveix,
  ) async {
    if (tall.isCompleted) throw const ConnexioTallada();
    final arribada = Completer<String?>();
    void acaba(String? text) {
      if (!arribada.isCompleted) arribada.complete(text);
    }

    _espera = (trama) {
      if (trama.index == index && serveix(trama.text)) acaba(trama.text);
    };
    // El límit compta des d'abans d'enviar: un enviament encallat tampoc no pot
    // aturar la cua per sempre.
    final rellotge = Timer(limit, () {
      if (!tall.isCompleted) _potArribarTard = true;
      acaba(null);
    });
    try {
      final numero = index.toString().padLeft(2, '0');
      return await Future.any([
        tall.future.then((_) => null),
        // Si falla l'enviament, compta com un intent sense resposta.
        _enllac
            .envia(utf8.encode('!V$numero=$cos\$'))
            .then((_) => arribada.future, onError: (_) => arribada.future),
        arribada.future,
      ]);
    } finally {
      rellotge.cancel();
      _espera = null;
    }
  }
}
