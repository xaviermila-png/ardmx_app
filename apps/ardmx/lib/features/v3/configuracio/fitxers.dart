import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Desar i triar fitxers amb les pantalles d'Android.
class Fitxers {
  const Fitxers();

  // La carpeta Baixades. Si el mòbil no l'entén, obre l'última que s'ha fet
  // servir.
  static const _baixades =
      'content://com.android.externalstorage.documents/document/primary:Download';

  /// false si l'usuari ho deixa córrer.
  Future<bool> desa(String nom, String text) async =>
      await FilePicker.saveFile(
        fileName: nom,
        type: FileType.custom,
        allowedExtensions: ['json'],
        initialDirectory: _baixades,
        bytes: Uint8List.fromList(utf8.encode(text)),
      ) !=
      null;

  /// El text del fitxer triat, o null si l'usuari ho deixa córrer.
  ///
  /// Deixa triar qualsevol fitxer: molts que arriben per missatge no diuen que
  /// són JSON, i no es podrien tocar.
  Future<String?> tria() async {
    final triat = await FilePicker.pickFiles(
      type: FileType.any,
      initialDirectory: _baixades,
    );
    final cami = triat?.files.singleOrNull?.path;
    if (cami == null) return null;
    final f = File(cami);
    // Una còpia amb 32 aparells no arriba a 2 MB.
    if (await f.length() > 8 << 20) return '';
    return utf8.decode(await f.readAsBytes(), allowMalformed: true);
  }
}

final fitxersProvider = Provider<Fitxers>((ref) => const Fitxers());
