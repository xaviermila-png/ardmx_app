/// Textos de les pantalles v3, junts perquè siguin fàcils de canviar.
class TextosV3 {
  const TextosV3._();

  // Seccions
  static const xarxa = 'Xarxa';
  static const escenes = 'Escenes';
  static const cicle = 'Cicle';
  static const encaraNo =
      'Aquesta part encara no és feta. Arribarà en els passos següents.';

  // Connexió
  static const sensePessebre = 'ARDMX EVO';
  static const connectat = 'Connectat';
  static const tornaALlegir = 'Torna a llegir l’EVO';
  static const desconnecta = 'Desconnecta';
  static const voldriesDesconnectar = 'Vols desconnectar-te de l’EVO?';
  static const llegint = 'Llegint el que hi ha a l’EVO…';
  static const tallada =
      'S’ha tallat la connexió amb l’EVO. No es pot canviar res fins que '
      'torni.';
  static const tornaAConnectar = 'Torna a connectar';
  static const connectant = 'Connectant…';
  static const tornaAProvar = 'Torna-ho a provar';

  // Botons generals
  static const cancella = 'Cancel·la';
  static const canvia = 'Canvia';
  static const mesOpcions = 'Més opcions';

  // Xarxa
  static const canalsOcupats = 'Canals DMX ocupats';
  static const lliures = 'lliures';
  static const afegeixDispositiu = 'Afegeix un dispositiu';
  static const capDispositiu =
      'Encara no hi ha cap dispositiu. Afegeix el primer.';
  static const maximDispositius =
      'L’EVO ja té 32 dispositius, que és el màxim.';
  static String elements(int n) => n == 1 ? '1 element' : '$n elements';
  static String canals(int a, int b) => a == b ? 'canal $a' : 'canals $a a $b';

  // Afegir
  static const quinAparell = 'Quin aparell afegeixes?';
  static const triaAltre = 'Tria un altre aparell';
  static const comSeNDiu = 'Com se’n diu?';
  static const perExemple = 'Per exemple, on és o què il·lumina.';
  static const quinMode = 'En quin mode el tens?';
  static String modeCanals(int n) => '$n canals';
  static const afegeixLo = 'Afegeix-lo';
  static const posaAdreca = 'Ara posa la mateixa adreça a l’aparell: ';

  // Adreça
  static const adreca = 'Adreça DMX';
  static const menys = 'Una adreça menys';
  static const mes = 'Una adreça més';
  static const canviaAdreca = 'Canvia l’adreça';
  static const dipTitol = 'Interruptors del descodificador';
  static String dipPosicio(List<int> on) {
    final quins = on.length > 1
        ? '${on.take(on.length - 1).join(', ')} i ${on.last}'
        : 'només ${on.single == 1 ? 'l’1' : 'el ${on.single}'}';
    return 'A ON: $quins. La resta, a OFF.';
  }

  static const dipDeu = 'Si n’hi ha un 10, no el toquis.';
  static String adrecaRang(int maxim) =>
      'Ha de ser un número de l’1 al $maxim.';
  static String adrecaLliure(int a, int b) =>
      'Lliure. Ocuparà ${a == b ? 'el canal $a' : 'els canals $a a $b'}.';
  static String adrecaTrepitja(String nom, int a, int b) =>
      'Trepitja «$nom», que ocupa ${a == b ? 'el canal $a' : 'els canals $a a $b'}.';
  static String capLloc(int n) => 'No queden $n canals lliures seguits.';
  static String ocupa(int a, int b) =>
      a == b ? 'Ocupa el canal $a' : 'Ocupa els canals $a a $b';
  static String adrecaCanviada(int a) =>
      'Adreça canviada. Posa també el $a a l’aparell.';

  // Un dispositiu
  static const queHiHa = 'Què hi ha connectat';
  static const posaNoms = 'Posa un nom a cada llum.';
  static const posaNomsIProva =
      'Posa un nom a cada llum. Amb «Prova» fa pampallugues uns segons, i '
      'així saps quin és.';
  static const canviaNom = 'Canvia el nom';
  static const treu = 'Treu el dispositiu';
  static const treuLo = 'Treu-lo';
  static String treure(String nom) => 'Vols treure «$nom»?';
  static String treureDetall(int a, int b) =>
      'Se n’esborraran els llums i els seus colors a totes les escenes '
      '(${canals(a, b)}). Els altres dispositius no es toquen.';
  static String tret(String nom) => '«$nom» tret.';
  static const prova = 'Prova';
  static const provant = 'Provant…';
  static const triaColor =
      'Encara no fa llum: li falta un color, que es tria a Escenes.';
  static const senseElements = 'Aquest dispositiu no té cap llum.';

  // Sortides del descodificador
  static String sortida(int n) => 'Sortida $n';
  static const llumDelFocus = 'Llum del focus';
  static const tiraRgb = 'Tira RGB';
  static const tresLlums = '3 llums';
  static const aMitges =
      'Aquesta sortida ha quedat a mitges. Tria què hi ha connectat i '
      's’acabarà de posar bé.';
  static const altraForma =
      'Aquesta sortida té una distribució que no es pot canviar des d’aquí.';
  static const separaTitol = 'Separa en 3 llums';
  static const separa = 'Separa';
  static const ajuntaTitol = 'Ajunta en una tira RGB';
  static const ajunta = 'Ajunta';
  static const nomsNous =
      'Posa un nom a cada llum. Els colors que es veuen es '
      'conserven.';
  static const nomNou = 'Com se’n dirà? Els colors que es veuen es conserven.';
  static String esPerdran(List<String> noms) => noms.length == 1
      ? 'Es perdrà el nom «${noms.single}».'
      : 'Es perdran els noms ${noms.take(noms.length - 1).map((n) => '«$n»').join(', ')} i «${noms.last}».';
  static String nomCanal(int c) => 'Nom del llum del canal $c';
  static const nomTira = 'Nom de la tira';
  static const nomLlum = 'Nom del llum';

  // Feines en curs
  static const afegint = 'Afegint el dispositiu…';
  static const canviant = 'Canviant…';
  static const traient = 'Traient el dispositiu…';
  static const separant = 'Separant…';
  static const ajuntant = 'Ajuntant…';
}
