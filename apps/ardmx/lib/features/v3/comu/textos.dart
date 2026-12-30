import '../dades/model.dart';

/// Textos de les pantalles v3, junts perquè siguin fàcils de canviar.
class TextosV3 {
  const TextosV3._();

  // Seccions
  static const pessebre = 'Pessebre';
  static const xarxa = 'Xarxa';
  static const escenes = 'Escenes';
  static const cicle = 'Cicle';

  // Pessebre
  static const calFirmware =
      'Aquesta part necessita el firmware 3.2 o posterior. Actualitza l’EVO '
      'per fer-la servir. La Xarxa i les Escenes funcionen igualment.';
  static const araMateix = 'Ara mateix';
  static const estasConfigurant = 'Estàs configurant';
  static String aturatA(String escena) => 'Aturat a $escena';
  static const mentreConfigures =
      'Mentre configures, ni el cicle ni el polsador no canvien els llums.';
  static const cicleEnMarxa = 'Cicle en marxa';
  static const cicleEnPausa = 'Cicle en pausa';
  static const cicleAturat = 'Cicle aturat';
  static const esperaPolsador = 'Espera el polsador';
  static String deA(String a, String b) => 'De $a a $b';
  static String tempsDe(String ara, String total) => '$ara de $total';
  static String escenaTal(int numero, String nom) =>
      nom.isEmpty ? 'Escena $numero' : 'Escena $numero $nom';
  static const sempreAixi = 'Es queda sempre així.';
  static const unicaEscena = 'És l’única escena que hi ha.';
  static String esVeu(String escena) => 'Es veu l’escena $escena.';
  static const tornaEnMarxa = 'Torna’l a posar en marxa';
  static const tornaEsperar = 'Torna a esperar el polsador';
  static const tornaFixa = 'Torna a l’escena fixa';
  static const acabaConfigurar = 'Acaba de configurar';
  static const queHaDeFer = 'Què ha de fer';
  static const unaEscenaFixa = 'Una escena fixa';
  static const unaEscenaFixaDetall = 'Sempre la mateixa llum, sense cicle.';
  static const cicleAutomatic = 'Cicle automàtic';
  static const cicleAutomaticDetall = 'Es va repetint tot sol.';
  static const cicleAmbPolsador = 'Cicle amb polsador';
  static const cicleAmbPolsadorDetall =
      'Fa una volta cada cop que algú el prem.';
  static const calMesEscenes = 'Cal més d’una escena.';
  static const quedaDesat =
      'Queda desat. També és el que farà quan li torni el corrent.';
  static const encaraNoTriat =
      'Encara no has triat res. Quan li torni el corrent, ensenyarà '
      'l’escena 1.';

  // Cicle
  static const engega = 'Engega';
  static const engegaAra = 'Engega ara';
  static const pausa = 'Pausa';
  static const atura = 'Atura';
  static const engegat = 'Engegat';
  static const enPausa = 'En pausa';
  static const aturat = 'Aturat';
  static const aPunt = 'A punt per començar';
  static String esProva(String escena) =>
      'És una prova: en aturar-lo, tornarà a l’escena fixa ($escena).';
  static const cicleUnaEscena =
      'Cal més d’una escena. Afegeix-ne una altra a Escenes.';
  static const comCanvia = 'Com canvia cada llum';
  static const elsNumeros =
      'Els números són les escenes. Entre l’una i l’altra hi ha la transició.';
  static String franjaCicle(String nom) => 'Com canvia $nom durant el cicle';
  static const quantDura = 'Quant dura';
  static String transicioA(String escena) => 'Transició a $escena';
  static String menysDurada(String nom) => 'Menys durada, $nom';
  static String mesDurada(String nom) => 'Més durada, $nom';
  static String escriuDurada(String nom) => 'Escriu quant dura, $nom';
  static String quantDuraAixo(String nom) => 'Quant dura «$nom»?';
  static const minuts = 'Minuts';
  static const segons = 'Segons';
  static const duradaRang =
      'De 0,1 segons a 70 minuts. Hi pots posar dècimes: 6,5.';

  // Escenes
  static const esVeuAra = 'El pessebre ensenya aquesta escena ara mateix.';
  static const totsElsLlums = 'Tots els llums';
  static const capLlum =
      'Encara no hi ha cap llum. Afegeix un dispositiu a la Xarxa.';
  static const llegintEscena = 'Llegint…';
  static String obreControl(String nom) =>
      'Color, intensitat i transició de $nom';
  static const canviaNomEscena = 'Canvia el nom de l’escena';
  static const exempleEscena = 'Per exemple, Dia, Capvespre o Nit.';
  static const afegeixEscena = 'Afegeix una escena';
  static const comComenca = 'Com vols que comenci?';
  static const copiaEscena = 'Copia l’escena anterior';
  static const comencaNegre = 'Comença en negre';
  static const recuperaEscena = 'Recupera la que hi havia';
  static const recuperaDetall =
      'L’EVO encara guarda una escena que es va treure. Si no la recuperes, '
      'es perdrà.';
  static const mesOpcionsEscena = 'Més opcions de les escenes';
  static const treuUltimaEscena = 'Treu l’última escena';
  static const treuLa = 'Treu-la';
  static const treureEscenaDetall =
      'Deixarà de sortir al cicle. L’EVO la guarda: la podràs recuperar quan '
      'tornis a afegir una escena.';

  // El cicle, en configurar una escena
  static const hiHaCicle = 'El cicle està en marxa';
  static const hiHaCicleDetall =
      'Per configurar una escena s’ha d’aturar, i el pessebre es quedarà en '
      'aquella escena. En sortir, el podràs tornar a engegar.';
  static const hiHaPolsador = 'L’EVO espera el polsador';
  static const hiHaPolsadorDetall =
      'Mentre configuris les escenes, el polsador no engegarà el cicle. En '
      'sortir, el podràs tornar a activar.';
  static const continua = 'Continua';
  static const tornaCicle = 'Vols tornar a engegar el cicle?';
  static String tornaCicleDetall(String escena) =>
      'S’ha aturat per configurar les escenes. Si no l’engegues, el pessebre '
      'es quedarà a «$escena».';
  static const tornaPolsador = 'Vols tornar a activar el polsador?';
  static const tornaPolsadorDetall =
      'S’ha desactivat per configurar les escenes. Si no l’actives, en '
      'prémer-lo no passarà res.';
  static const deixaParat = 'Deixa-ho parat';
  static const vesFixa = 'Vols tornar a l’escena fixa?';
  static String vesFixaDetall(String fixa, String ara) =>
      'La que ha de quedar sempre és «$fixa». Ara es veu «$ara», que és la que '
      'estaves configurant.';
  static const tornaHi = 'Torna-hi';
  static const deixaAixi = 'Deixa-ho així';
  static const cincMinuts =
      ' Si et desconnectes sense fer-ho, l’EVO ho farà tot sol al cap de '
      '5 minuts.';
  static const engegaCicle = 'Engega’l';
  static const activaPolsador = 'Activa’l';
  static const cicleQuedaAturat =
      'El cicle estava aturat per configurar les escenes. Si l’EVO no s’ha '
      'apagat, continua aturat: torna a connectar per engegar-lo.';
  static const quedaConfigurant =
      'Estaves configurant les escenes. Si no et tornes a connectar, al cap de '
      '5 minuts l’EVO tornarà a fer el que hi ha desat.';

  // El control d'un llum
  static const unSolLlum = 'Un sol llum';
  static const roda = 'Roda de color. També pots triar un dels colors de sota.';
  static const intensitat = 'Intensitat';
  static const apagat =
      'Està apagat. Apuja la intensitat per veure’n el color.';
  static String nomAtribut(String tipus, int canal) => switch (tipus) {
    'I' => 'Intensitat',
    'R' => 'Vermell',
    'G' => 'Verd',
    'B' => 'Blau',
    'W' => 'Blanc',
    'E' => 'Estroboscopi',
    _ => 'Canal $canal, no determinat',
  };
  static String surtDmx(List<String> valors) =>
      'Al DMX surt: ${valors.join(', ')}.';
  static String capA(String escena) => 'Cap a $escena';
  static String dura(String t) => 'dura $t';
  static String als(String t) => 'als $t';
  static const franja = 'Com canvia el llum durant la transició';
  static const lineal = 'Lineal';
  static const inSuau = 'In suau';
  static const outSuau = 'Out suau';
  static const salt = 'Salt';
  static const comenca = 'Comença';
  static const acaba = 'Acaba';
  static const deCop = 'Canvia de cop';
  static const noCanvia =
      'No canvia: a les dues escenes està igual, i no li cal cap transició.';
  static const unaSolaEscena =
      'Amb una sola escena no hi ha cap transició. Afegeix-ne una altra.';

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
  static const talladaComprova =
      'Comprova que l’EVO té corrent i que ets a prop.';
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

  /// Els canals de veritat, comptant l'adreça del dispositiu.
  static String canalsDe(EstatEvo estat, ElementEvo e) {
    final adreca = estat.dispositiu(e.id.dispositiu)?.adreca ?? 1;
    final c = [for (final a in e.atributs) adreca + a.canal - 1];
    return c.last - c.first == c.length - 1
        ? canals(c.first, c.last)
        : 'canals ${c.join(', ')}';
  }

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
  static const adrecaActual = 'És l’adreça d’ara.';
  static String adrecaTrepitja(String nom, int a, int b) =>
      'Trepitja «$nom», que ocupa ${a == b ? 'el canal $a' : 'els canals $a a $b'}.';
  static String capLloc(int n) => 'No queden $n canals lliures seguits.';
  static String ocupa(int a, int b) =>
      a == b ? 'Ocupa el canal $a' : 'Ocupa els canals $a a $b';
  static String adrecaCanviada(int a) =>
      'Adreça canviada. Posa també el $a a l’aparell.';

  // Un dispositiu
  static const queHiHa = 'Què hi ha connectat';
  static const posaNoms =
      'Toca el cercle d’un llum per canviar-ne el color i la intensitat.';
  static const posaNomsIProva =
      'Toca el cercle d’un llum per canviar-ne el color i la intensitat. Amb '
      '«Prova» fa pampallugues uns segons, i així saps quin és.';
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
      'Encara no fa llum: li falta un color. Toca el cercle per triar-lo.';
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
  static const afegintEscena = 'Afegint l’escena…';
  static const traientEscena = 'Traient l’escena…';
}
