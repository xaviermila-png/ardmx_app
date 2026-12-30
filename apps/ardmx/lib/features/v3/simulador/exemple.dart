import 'evo_simulat.dart';

/// El pessebre d'exemple: 2 descodificadors, 1 focus RGBW i 3 escenes, en
/// Automàtic. També surt a les captures de la documentació.
void posaExemple(EvoSimulat evo) {
  for (final m in [
    'V68=Cova dels pastors',
    'V84=0|3',
    'V84=1|Dia|200|200',
    'V84=2|Capvespre|200|300',
    'V84=3|Nit|200|200',
    'V80=1|1|12|descodificador-generic-12|Llums de la cova',
    'V81=1|1|Foc|I:1',
    'V81=1|2|Torxa|I:2',
    'V81=1|3|Habitació|I:3',
    'V81=1|4|Entrada|R:4|G:5|B:6',
    'V81=1|5|Celler|R:7|G:8|B:9',
    'V81=1|6|Ambient|R:10|G:11|B:12',
    'V80=2|13|4|focus-generic-rgbw-4|Focus de la dreta',
    'V81=2|1|Focus dreta|R:1|G:2|B:3|W:4',
    'V80=3|17|12|descodificador-generic-12|Fons del cel',
    'V81=3|1|Cel de dalt|R:1|G:2|B:3',
    'V81=3|2|Horitzó|R:4|G:5|B:6',
    'V81=3|3|Lluna|R:7|G:8|B:9',
    'V81=3|4|Muntanya|R:10|G:11|B:12',
    for (final (e, color, percent) in [
      ('1|1', '', [20, 70, 40]),
      ('1|2', '', [0, 45, 60]),
      ('1|3', '', [0, 30, 50]),
      ('1|4', 'R:255|G:122|B:20|', [0, 65, 100]),
      ('1|5', 'R:255|G:150|B:40|', [0, 50, 35]),
      ('1|6', 'R:255|G:110|B:50|', [10, 55, 20]),
      ('2|1', 'R:240|G:125|B:40|W:20|', [100, 60, 15]),
      ('3|1', 'R:180|G:70|B:255|', [100, 45, 10]),
      ('3|2', 'R:255|G:70|B:15|', [80, 85, 0]),
      ('3|3', 'R:225|G:235|B:255|', [0, 15, 80]),
      ('3|4', 'R:255|G:100|B:180|', [50, 30, 5]),
    ])
      for (var s = 1; s <= 3; s++)
        'V82=$e|$s|${e == '1|4' && s == 3 ? 'R:0|G:17|B:255|' : color}'
            'I:${(percent[s - 1] * 2.55).round()}',
    'V82=1|4|3|I:38',
    'V83=1|4|2|3|20|80',
    'V88=final|1',
  ]) {
    final resposta = evo.respon(m);
    assert(resposta != null && !resposta.contains('ERROR'), '$m: $resposta');
  }
}
