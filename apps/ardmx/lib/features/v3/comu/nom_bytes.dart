import 'dart:convert';

import 'package:flutter/services.dart';

/// L'EVO compta els noms en bytes, i una lletra amb accent en gasta dos.
/// Treu els caràcters del protocol i talla sense partir cap lletra.
String tallaNom(String text, int maxBytes) {
  final net = text.replaceAll(RegExp(r'[!$|\n\r]'), '');
  final tros = StringBuffer();
  var bytes = 0;
  for (final r in net.runes) {
    final lletra = String.fromCharCode(r);
    bytes += utf8.encode(lletra).length;
    if (bytes > maxBytes) break;
    tros.write(lletra);
  }
  return tros.toString();
}

/// No deixa escriure un nom més llarg del que l'EVO pot desar.
class LimitBytes extends TextInputFormatter {
  const LimitBytes(this.maxBytes);

  final int maxBytes;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue vell,
    TextEditingValue nou,
  ) {
    // Una lletra a mig fer (accents, teclats que prediuen) no es toca.
    if (nou.composing.isValid && !nou.composing.isCollapsed) {
      if (utf8.encode(nou.text).length <= maxBytes) return nou;
    }
    final text = tallaNom(nou.text, maxBytes);
    if (text == nou.text) return nou;
    final cursor = nou.selection.end.clamp(0, text.length);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
