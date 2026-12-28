/// Per on es parla amb l'EVO. Les pantalles i la cua no saben res del
/// Bluetooth: per anar al navegador d'un PC, n'hi haurà prou amb una altra
/// classe com aquesta.
abstract interface class EnllacEvo {
  /// El que arriba, en trossos de qualsevol mida.
  Stream<List<int>> get entrada;

  /// Acaba quan l'EVO ha rebut tots els bytes. Falla si no hi ha connexió.
  Future<void> envia(List<int> bytes);

  /// Demana una connexió més ràpida, o torna a la normal. Pot fallar.
  Future<void> posaRapida(bool rapida);
}
