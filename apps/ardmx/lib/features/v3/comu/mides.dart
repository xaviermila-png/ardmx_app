import 'package:flutter/rendering.dart';

/// Mides de la v3, juntes perquè siguin fàcils de canviar.
class MidesV3 {
  const MidesV3._();

  static const ampladaLlistaIDetall = 840.0;

  /// Un mòbil girat pot passar de 840 dp d'amplada, però és molt baix.
  static const alcadaLlistaIDetall = 480.0;

  static const boto = 48.0;

  /// La barra de dalt quan el gràfic del cicle ocupa tota la pantalla.
  static const barraBaixa = 48.0;

  /// El que es veu dels botons de dins de les targetes (EstilsV3.botoTargeta).
  static const botoTargeta = 40.0;
  static const margeBotoTargeta = 16.0;
  static const radiBoto = 12.0;
  static const radiTargeta = 14.0;

  /// En una pantalla ampla però d'una sola columna, el contingut no s'estira més.
  static const ampladaMaxima = 640.0;
  static const marge = 16.0;

  /// Amplada mínima perquè el títol i l'adreça vagin de costat.
  static const ampladaTitolIAdreca = 560.0;

  static const dialeg = BoxConstraints(minWidth: 280, maxWidth: 460);
}

/// Llista i detall junts (tauleta) o una pantalla cada vegada (mòbil). Es
/// decideix per la mida de la finestra, no pel tipus d'aparell. [finestra] ha
/// de ser la de MediaQuery, que no canvia quan surt el teclat.
bool llistaIDetallJunts(Size finestra) =>
    finestra.width >= MidesV3.ampladaLlistaIDetall &&
    finestra.height >= MidesV3.alcadaLlistaIDetall;

/// Un mòbil dret, que de costat quedarà com diu [mobilGirat].
bool mobilDret(Size finestra) =>
    finestra.height > finestra.width &&
    finestra.width < MidesV3.alcadaLlistaIDetall;

/// Un mòbil de costat: ample, però massa baix per a la vista de tauleta.
bool mobilGirat(Size finestra) =>
    finestra.width > finestra.height &&
    finestra.height < MidesV3.alcadaLlistaIDetall;
