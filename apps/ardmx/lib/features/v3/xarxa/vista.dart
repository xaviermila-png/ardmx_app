import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dades/cataleg.dart';
import '../dades/model.dart';

/// Què ensenya la Xarxa. En una tauleta, la llista hi és sempre i això és el
/// que va al costat; en un mòbil, ocupa tota la pantalla.
sealed class VistaXarxa {
  const VistaXarxa();
}

class VistaLlista extends VistaXarxa {
  const VistaLlista();
}

class VistaDispositiu extends VistaXarxa {
  const VistaDispositiu(this.numero);
  final int numero;
}

/// El color, la intensitat i la transició d'un llum del dispositiu.
class VistaElement extends VistaXarxa {
  const VistaElement(this.id);
  final IdElement id;
}

class VistaTriaAparell extends VistaXarxa {
  const VistaTriaAparell();
}

class VistaNou extends VistaXarxa {
  const VistaNou(this.model);
  final ModelAparell model;
}

final vistaXarxaProvider =
    NotifierProvider.autoDispose<ControlVista, VistaXarxa>(ControlVista.new);

class ControlVista extends Notifier<VistaXarxa> {
  @override
  VistaXarxa build() => const VistaLlista();

  void obre(VistaXarxa vista) => state = vista;

  /// false si ja era a la llista.
  bool enrere() {
    if (state is VistaLlista) return false;
    state = switch (state) {
      VistaNou() => const VistaTriaAparell(),
      VistaElement(:final id) => VistaDispositiu(id.dispositiu),
      _ => const VistaLlista(),
    };
    return true;
  }
}
