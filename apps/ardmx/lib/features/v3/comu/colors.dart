import 'dart:ui';

/// Colors de la v3, junts perquè siguin fàcils de canviar.
class ColorsV3 {
  const ColorsV3._();

  static const morat = Color(0xFF5E35B1);
  static const moratFosc = Color(0xFF3F2380);
  static const moratClar = Color(0xFF7E57C2);
  static const moratFons = Color(0xFFEFEAFB);

  static const text = Color(0xFF202124);
  static const textFluix = Color(0xFF5F6368);
  static const vora = Color(0xFFDDD6EE);
  static const voraCamp = Color(0xFF85808F);

  /// Un canal que no fa llum, o un valor que encara no s'ha llegit.
  static const senseLlum = Color(0xFFE4E1EA);

  static const be = Color(0xFF1E6B35);
  static const mal = Color(0xFFA8321A);

  /// El vermell dels interruptors DIP de debò.
  static const dip = Color(0xFFC62828);

  /// Un per dispositiu, per ordre d'adreça; després es repeteixen.
  static const dispositius = [morat, moratClar, moratFosc];

  static Color dispositiu(int posicio) =>
      dispositius[posicio % dispositius.length];
}
