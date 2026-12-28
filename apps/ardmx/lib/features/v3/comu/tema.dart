import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/ardmx_theme.dart';

/// Tema de les pantalles v3: sempre clar i amb la Poppins que va dins de
/// l'app. Les pantalles One i EVO v2 continuen amb el seu.
class TemaV3 {
  const TemaV3._();

  static const lletra = 'Poppins';

  static ThemeData get clar {
    final base = ArdmxTheme.light;
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: lletra),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: lletra),
      appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
          fontFamily: lletra,
        ),
      ),
    );
  }
}

/// La llicència de Poppins (OFL) s'ha de distribuir amb la lletra.
void registraLlicenciaPoppins() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      TemaV3.lletra,
    ], await rootBundle.loadString('assets/fonts/Poppins-OFL.txt'));
  });
}
