import 'dart:async';

/// Per als controls lliscants: un sol enviament en curs per clau. El que arriba
/// mentrestant s'ajunta, i quan torna la resposta s'envia tot d'un cop. Així no
/// s'acumulen missatges i l'últim valor surt sempre.
class UltimValor<K, V> {
  UltimValor({required this.envia, required this.ajunta});

  final Future<void> Function(K clau, V valor) envia;
  final V Function(V vell, V nou) ajunta;

  final Map<K, _EnCurs<V>> _enCurs = {};

  /// Acaba quan ja no queda res pendent d'aquesta clau. Falla només si ha
  /// fallat l'últim enviament.
  Future<void> posa(K clau, V valor) {
    final curs = _enCurs[clau];
    if (curs != null) {
      curs.pendent = curs.tePendent ? ajunta(curs.pendent as V, valor) : valor;
      curs.tePendent = true;
      return curs.fi.future;
    }
    final nou = _enCurs[clau] = _EnCurs<V>();
    _buida(clau, nou, valor);
    return nou.fi.future;
  }

  bool get teRes => _enCurs.isNotEmpty;

  /// Espera que s'hagi enviat tot, vagi com vagi.
  Future<void> acaba() async {
    while (_enCurs.isNotEmpty) {
      await _enCurs.values.first.fi.future.catchError((_) {});
    }
  }

  Future<void> _buida(K clau, _EnCurs<V> curs, V primer) async {
    var valor = primer;
    while (true) {
      Object? error;
      StackTrace? traca;
      try {
        await envia(clau, valor);
      } catch (e, t) {
        error = e;
        traca = t;
      }
      if (curs.tePendent) {
        valor = curs.pendent as V;
        curs.pendent = null;
        curs.tePendent = false;
        continue;
      }
      _enCurs.remove(clau);
      if (error == null) {
        curs.fi.complete();
      } else {
        curs.fi.completeError(error, traca);
      }
      return;
    }
  }
}

class _EnCurs<V> {
  final Completer<void> fi = Completer();
  V? pendent;
  bool tePendent = false;
}
