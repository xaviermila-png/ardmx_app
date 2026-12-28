import 'dart:convert';

/// Una trama `!Vxx=text$` sencera.
typedef Trama = ({int index, String text});

/// Ajunta els trossos que arriben. Es treballa amb bytes perquè una lletra amb
/// accent pot arribar partida entre dos paquets.
///
/// No és el descodificador de les pantalles v2: aquell converteix V01-V60 en
/// números, i si es perd el final d'una trama l'ajunta amb la següent. Aquí
/// una trama sempre comença a l'últim `!`.
class LectorTrames {
  static const _inici = 0x21, _final = 0x24;
  static final _forma = RegExp(r'^V(\d+)=(.*)$', dotAll: true);

  final List<int> _dades = [];
  bool _dins = false;

  Iterable<Trama> afegeix(List<int> bytes) {
    final trames = <Trama>[];
    for (final b in bytes) {
      if (b == _inici) {
        _dades.clear();
        _dins = true;
      } else if (b == _final && _dins) {
        final m = _forma.firstMatch(utf8.decode(_dades, allowMalformed: true));
        if (m != null) {
          trames.add((index: int.parse(m[1]!), text: m[2]!));
        }
        _dins = false;
      } else if (_dins) {
        _dades.add(b);
      }
    }
    return trames;
  }
}
