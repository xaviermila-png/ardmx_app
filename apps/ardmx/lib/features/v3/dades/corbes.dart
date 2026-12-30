import 'model.dart';

/// El progrés d'una transició va de 0 a [progresComplet], com al firmware.
const progresComplet = 100000;

/// El valor d'un canal a mitja transició, de [v0] a [v1]. És la mateixa
/// fórmula, amb els mateixos enters, que interpolar() del firmware: vegeu
/// test/v3/corbes_test.dart, que les compara.
int interpola(int v0, int v1, int progres, Transicio tr) {
  final inici = tr.inici * (progresComplet ~/ 100);
  final fi = tr.fi * (progresComplet ~/ 100);
  if (progres >= fi) return v1;
  if (progres <= inici || tr.corba == Corba.salt) return v0;

  final t = (progres - inici) ~/ (tr.fi - tr.inici);
  final f = switch (tr.corba) {
    Corba.outSuau => 1000 - ((1000 - t) * (1000 - t)) ~/ 1000,
    Corba.inSuau => (t * t) ~/ 1000,
    _ => t,
  };
  return v0 + ((v1 - v0) * f) ~/ 1000;
}
