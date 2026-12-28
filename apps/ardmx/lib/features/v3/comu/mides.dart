import 'dart:ui';

/// Mides de la v3, juntes perquè siguin fàcils de canviar.
class MidesV3 {
  const MidesV3._();

  static const ampladaLlistaIDetall = 840.0;

  /// Un mòbil girat pot passar de 840 dp d'amplada, però és molt baix.
  static const alcadaLlistaIDetall = 480.0;

  static const boto = 48.0;
}

/// Llista i detall junts (tauleta) o una pantalla cada vegada (mòbil). Es
/// decideix per la mida de la finestra, no pel tipus d'aparell. [finestra] ha
/// de ser la de MediaQuery, que no canvia quan surt el teclat.
bool llistaIDetallJunts(Size finestra) =>
    finestra.width >= MidesV3.ampladaLlistaIDetall &&
    finestra.height >= MidesV3.alcadaLlistaIDetall;
