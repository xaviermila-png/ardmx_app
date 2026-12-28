import 'package:flutter/painting.dart';

import 'colors.dart';

/// Mides de lletra del disseny. La família la posa el tema.
class EstilsV3 {
  const EstilsV3._();

  static const titol = TextStyle(
    fontSize: 26,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );
  static const subtitol = TextStyle(fontSize: 20, fontWeight: FontWeight.w600);
  static const nom = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
  static const camp = TextStyle(fontSize: 16, fontWeight: FontWeight.w500);
  static const etiqueta = TextStyle(fontSize: 15, fontWeight: FontWeight.w500);
  static const text = TextStyle(fontSize: 15, height: 1.45);
  static const textFluix = TextStyle(
    fontSize: 15,
    height: 1.45,
    color: ColorsV3.textFluix,
  );
  static const petit = TextStyle(fontSize: 14, color: ColorsV3.textFluix);
}
