import '../dades/model.dart';

/// Qualsevol cosa que pot fallar parlant amb l'EVO.
sealed class ErrorComunicacio implements Exception {
  const ErrorComunicacio();

  /// Per ensenyar a la pantalla. [estat] serveix per dir noms i no números.
  String missatge([EstatEvo? estat]);

  @override
  String toString() => missatge();
}

/// L'EVO ha respost `ERROR|motiu`, o `ERROR|motiu|detall`, i no ha canviat res.
class ErrorEvo extends ErrorComunicacio {
  const ErrorEvo(this.index, this.motiu, [this.detall]);

  final int index;
  final String motiu;
  final String? detall;

  @override
  String missatge([EstatEvo? estat]) {
    switch (motiu) {
      case 'trepitja':
        final d = estat?.dispositiu(int.tryParse(detall ?? '') ?? 0);
        return d == null
            ? 'Aquesta adreça trepitja un altre aparell.'
            : 'Trepitja «${d.nom}», que ocupa els canals ${d.adreca} a ${d.ultimCanal}.';
      case 'canals' || 'canal':
        return "Aquests canals no són bons: han d'anar de l'1 al $maxCanals.";
      case 'ocupat':
        return 'Aquest canal ja és d’un altre llum.';
      case 'repetit':
        return 'Hi ha un canal o un atribut repetit.';
      case 'dispositiu':
        return 'Aquest aparell ja no és a l’EVO.';
      case 'element':
        return 'Aquest llum ja no és a l’EVO.';
      case 'atribut' || 'valor':
        return 'Aquest llum no admet aquest valor.';
      case 'escena' || 'transicio':
        return 'Aquesta escena no existeix.';
      case 'nombre':
        return 'Aquest nombre d’escenes no és bo.';
      case 'corba' || 'percentatge':
        return 'Aquesta transició no és bona.';
      case 'durada':
        return 'Aquesta durada no és bona: el mínim és de 0,1 segons.';
      case 'escenes':
        return 'Per fer un cicle cal més d’una escena.';
      case 'cicle':
        return 'El cicle no pot durar més de 70 minuts.';
      default:
        return 'L’EVO no ha acceptat el canvi ($motiu).';
    }
  }

  @override
  String toString() => 'V$index: $motiu${detall == null ? '' : ' $detall'}';
}

class SenseResposta extends ErrorComunicacio {
  const SenseResposta();

  @override
  String missatge([EstatEvo? estat]) => 'L’EVO no respon.';
}

/// En rellegir l'EVO després d'importar, no hi ha el mateix que al fitxer.
class ImportacioDiferent extends ErrorComunicacio {
  const ImportacioDiferent();

  @override
  String missatge([EstatEvo? estat]) =>
      'El que ha quedat a l’EVO no és igual que el fitxer.';
}

class ConnexioTallada extends ErrorComunicacio {
  const ConnexioTallada();

  @override
  String missatge([EstatEvo? estat]) => 'S’ha tallat la connexió amb l’EVO.';
}
