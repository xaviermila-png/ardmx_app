import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/ardmx_theme.dart';
import 'colors.dart';
import 'mides.dart';

/// Tema de les pantalles v3: sempre clar i amb la Poppins que va dins de
/// l'app. Les pantalles One i EVO v2 continuen amb el seu.
class TemaV3 {
  const TemaV3._();

  static const lletra = 'Poppins';

  static ThemeData get clar {
    final base = ArdmxTheme.light;
    final textos = base.textTheme.apply(
      fontFamily: lletra,
      bodyColor: ColorsV3.text,
      displayColor: ColorsV3.text,
    );
    const forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(MidesV3.radiBoto)),
    );
    const minim = Size(64, MidesV3.boto);
    final textBoto = textos.labelLarge!.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w500,
    );
    OutlineInputBorder vora(Color color, [double gruix = 1]) =>
        OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: color, width: gruix),
        );
    TextStyle seccio(bool triada) => textos.labelMedium!.copyWith(
      fontSize: 13,
      fontWeight: triada ? FontWeight.w600 : FontWeight.w500,
      color: triada ? ColorsV3.morat : ColorsV3.textFluix,
    );
    IconThemeData icona(bool triada) => IconThemeData(
      size: 24,
      color: triada ? ColorsV3.morat : ColorsV3.textFluix,
    );
    return base.copyWith(
      textTheme: textos,
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: lletra),
      appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
          fontFamily: lletra,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: minim,
          shape: forma,
          textStyle: textBoto.copyWith(fontWeight: FontWeight.w600),
          disabledBackgroundColor: const Color(0xFFE4E1EA),
          disabledForegroundColor: ColorsV3.textFluix,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: minim,
          shape: forma,
          backgroundColor: Colors.white,
          foregroundColor: ColorsV3.morat,
          side: const BorderSide(color: ColorsV3.morat),
          textStyle: textBoto,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: minim,
          shape: forma,
          foregroundColor: ColorsV3.morat,
          textStyle: textBoto,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        border: vora(ColorsV3.voraCamp),
        enabledBorder: vora(ColorsV3.voraCamp),
        focusedBorder: vora(ColorsV3.morat, 2),
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 8,
        activeTrackColor: ColorsV3.morat,
        inactiveTrackColor: Color(0xFFE4E1EA),
        thumbColor: ColorsV3.morat,
        overlayColor: Color(0x225E35B1),
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 10),
        // El cercle no surt de l'amplada del control: es pot agafar tot.
        overlayShape: RoundSliderOverlayShape(overlayRadius: 10),
        trackShape: RoundedRectSliderTrackShape(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: ColorsV3.moratFons,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => seccio(s.contains(WidgetState.selected)),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => icona(s.contains(WidgetState.selected)),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.white,
        indicatorColor: ColorsV3.moratFons,
        selectedLabelTextStyle: seccio(true),
        unselectedLabelTextStyle: seccio(false),
        selectedIconTheme: icona(true),
        unselectedIconTheme: icona(false),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        textStyle: textos.bodyLarge,
        labelTextStyle: WidgetStatePropertyAll(textos.bodyLarge),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textos.titleLarge!.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: textos.bodyLarge!.copyWith(fontSize: 15),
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
