import '../dades/copia.dart';
import '../dades/model.dart';

/// Textos de les pantalles v3, junts perquè siguin fàcils de canviar.
class TextosV3 {
  const TextosV3._();

  // Pantalles
  static const menuPrincipal = 'Menú Principal';
  static const configuracio = 'Configuració';
  static const escenes = 'Escenes';
  static const cicle = 'Cicle';
  static const aparells = 'Aparells';
  static const eines = 'Eines';
  static const parametres = 'Paràmetres';
  static const enrere = 'Enrere';
  static const surt = 'Sortir';

  // Menú Principal
  static const automatic = 'Automàtic';
  static const manual = 'Manual';
  static String escenaTal(int numero, String nom) =>
      nom.isEmpty ? 'Escena $numero' : 'Escena $numero $nom';
  static const triaQueFa = 'Tria què fa el pessebre';
  static const encaraNoTriat =
      'Quan li torni el corrent, ensenyarà l’escena 1.';
  static const sempreAixi = 'Es queda sempre en aquesta escena.';
  static String provaEnMarxa(String escena) =>
      'S’està provant el cicle. Toca «$escena» per tornar-hi.';
  static const esperaAlgu = 'Espera que algú premi el polsador.';
  static const estaAturat = 'El cicle està aturat.';
  static const estaEnPausa = 'El cicle està en pausa.';
  static const nomesUnaEscena =
      'Només hi ha una escena, i és la que es veu. Per fer un cicle, '
      'afegeix-ne una altra a Configuració.';
  static String deA(String a, String b) => 'De $a a $b';
  static String canco(int n) => n == 0 ? 'Cançó: cap' : 'Cançó: $n';
  static String volum(int n) => 'Volum $n';
  static String cicleVa(String ara, String fase, String total) =>
      'Cicle: $fase. $ara de $total.';

  // Configuració
  static const mentreConfigures =
      'Mentre configures, el pessebre queda aturat. En tornar enrere, ';
  static const segueixEn = 'segueix en ';
  static const segueixNoTriat = 'podràs triar què fa.';

  // Eines
  static const calDuesEscenes =
      'Calen almenys dues escenes. Afegeix-ne una altra a Escenes.';
  static const calLlums = 'Encara no hi ha cap llum. Afegeix un aparell.';
  static const copiaTitol = 'Copia una escena';
  static const copiaExplica =
      'Posa els colors i les intensitats d’una escena a una altra. El nom, '
      'les durades i les transicions no es toquen.';
  static const de = 'De';
  static const a = 'A';
  static const copia = 'Copia';
  static String copiaSegur(String a, String b) => 'Vols copiar «$a» a «$b»?';
  static String copiaDetall(String b) =>
      'Es perdran els colors i les intensitats que hi ha ara a «$b».';
  static const bescanviaTitol = 'Bescanvia dues escenes';
  static const bescanviaExplica =
      'Canvia l’ordre del cicle: els llums i el nom d’una escena passen al '
      'lloc de l’altra. Les durades i les transicions es queden on són.';
  static const bescanvia = 'Bescanvia';
  static String bescanviaSegur(String a, String b) =>
      'Vols bescanviar «$a» i «$b»?';
  static const copiantEscena = 'Copiant l’escena…';
  static const bescanviantEscenes = 'Bescanviant les escenes…';
  static const fet = 'Fet.';
  static const copiaSeguretat = 'Exporta i importa';
  static const copiaSeguretatExplica =
      'Desa en un fitxer tot el que hi ha a l’EVO: aparells, llums, escenes, '
      'temps, cançó i sons programats. Serveix de còpia de seguretat o per '
      'passar-ho a un altre EVO. El nom Bluetooth i el PIN no hi van.';
  static const exporta = 'Exporta';
  static const importa = 'Importa';
  static const exportant = 'Llegint l’EVO…';
  static const important = 'Important…';
  static const comprovant = 'Comprovant…';
  static const exportat = 'S’ha desat el fitxer.';
  static const importat = 'S’ha importat tot, i s’ha comprovat a l’EVO.';
  static const noDesat = 'No s’ha pogut desar el fitxer.';
  static const noObert = 'No s’ha pogut obrir el fitxer.';
  static const importaSegur = 'Vols importar aquest fitxer?';
  static String importaDetall(CopiaEvo c) {
    String compta(int n, String un, String molts) =>
        '$n ${n == 1 ? un : molts}';
    String dos(int n) => '$n'.padLeft(2, '0');
    final nom = c.estat.pessebre.isEmpty
        ? 'Pessebre sense nom'
        : '«${c.estat.pessebre}»';
    final dia = switch (c.feta) {
      final f? =>
        ', del ${f.day}/${f.month}/${f.year} a les ${dos(f.hour)}:${dos(f.minute)}',
      null => '',
    };
    final parts = [
      compta(c.estat.nombreEscenes, 'escena', 'escenes'),
      compta(c.estat.dispositius.length, 'aparell', 'aparells'),
      compta(c.estat.elements.length, 'llum', 'llums'),
      if (c.sons.isNotEmpty)
        compta(
          c.sons.length,
          'so o canal programat',
          'sons o canals programats',
        ),
    ];
    return '$nom$dia: ${parts.join(', ')}.\n\n'
        'S’esborrarà tot el que hi ha ara a l’EVO. Si ho vols conservar, '
        'exporta-ho abans.\n\n'
        'Mentre dura, no apaguis l’EVO ni tanquis l’app.';
  }

  static const importaMitges =
      'L’EVO pot haver quedat a mitges: torna a importar el fitxer.';

  // Paràmetres
  static const nomPessebre = 'Nom del pessebre';
  static const descripcio = 'Descripció';
  static const cancoTitol = 'Cançó';
  static const cancoExplica = 'Sona durant el cicle, si hi ha reproductor.';
  static const cap = 'Cap';
  static const nomBluetooth = 'Nom Bluetooth';
  static const nomBluetoothExplica =
      'El que surt a la llista en connectar. Lletres sense accents, números i '
      'guions baixos.';
  static const nomBluetoothSegur = 'Vols canviar el nom Bluetooth?';
  static const nomBluetoothDetall =
      'L’EVO es reiniciarà i s’hi haurà de tornar a connectar.';
  static const reiniciant =
      'L’EVO es reinicia amb el nom nou. Espera uns segons i torna a '
      'connectar.';
  static const pinTitol = 'PIN';
  static const pinSense = 'Sense PIN: s’hi pot connectar tothom.';
  static const pinAmb = 'Cal aquest PIN per connectar-s’hi.';
  static const pinQuatre = 'Quatre xifres';
  static const posaPin = 'Posa el PIN';
  static const canviaPin = 'Canvia el PIN';
  static const treuPin = 'Treu el PIN';
  static const ensenyaPin = 'Ensenya el PIN';
  static const amagaPin = 'Amaga el PIN';
  static const pinPosat = 'PIN desat.';
  static const pinTret = 'PIN tret.';
  static const resetTitol = 'Reset de fàbrica';
  static const resetExplica =
      'Esborra els aparells, els llums, les escenes, els sons programats, el '
      'nom i la descripció. El nom Bluetooth i el PIN es queden.';
  static const resetBoto = 'Esborra-ho tot';
  static const resetSegur = 'Vols esborrar-ho tot?';
  static const resetDetall = 'No es pot desfer. $resetExplica';
  static const resetFet = 'S’ha esborrat tot.';
  static const desant = 'Desant…';

  // Cicle
  static const engega = 'Engega';
  static const continua = 'Continua';
  static const engegaAra = 'Engega ara';
  static const pausa = 'Pausa';
  static const atura = 'Atura';
  static const engegat = 'Engegat';
  static const enPausa = 'En pausa';
  static const aturat = 'Aturat';
  static const aPunt = 'A punt per començar';
  static const esperaPolsador = 'Espera el polsador';
  static const esProva =
      'Aquí el cicle és una prova. El que fa el pessebre cada dia es tria al '
      'Menú Principal.';
  static const esProvaNoTriat =
      'Encara no has triat què fa el pessebre. Si l’engegues, quedarà en '
      'Automàtic.';
  static const cicleUnaEscena =
      'Cal més d’una escena. Afegeix-ne una altra a Escenes.';
  static const comCanvia = 'Com canvia cada llum';
  static String alMoment(String temps) => 'Al $temps';
  static const deCostat = 'Gira el gràfic de costat';
  static const dret = 'Torna a posar la pantalla dreta';
  static const graficDurades =
      'Toca una escena o una transició de la barra per canviar quant dura.';
  static const graficExplica =
      'L’alçada és la intensitat. Buit vol dir apagat.';
  static const graficPerLlegir = 'El que és gris encara s’està llegint.';
  static const partAnterior = 'La part d’abans';
  static const partSeguent = 'La part següent';
  static const tanca = 'Tanca';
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
      'Encara no hi ha cap llum. Afegeix un aparell a Aparells.';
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

  static const quedaConfigurant =
      'Estaves configurant. Si no et tornes a connectar, al cap de 5 minuts '
      'l’EVO tornarà a fer el que hi ha triat al Menú Principal.';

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
  static const desconnecta = 'Desconnecta';
  static const llegint = 'Llegint el que hi ha a l’EVO…';
  static const tallada =
      'S’ha tallat la connexió amb l’EVO. No es pot canviar res fins que '
      'torni.';
  static const talladaComprova =
      'Comprova que l’EVO té corrent i que ets a prop.';
  static const tornaAConnectar = 'Torna a connectar';
  static const bluetoothConnectat = 'Connectat';
  static const senseConnexio = 'Sense connexió';
  static const connectant = 'Connectant…';
  static const tornaAProvar = 'Torna-ho a provar';

  // Botons generals
  static const cancella = 'Cancel·la';
  static const canvia = 'Canvia';
  static const mesOpcions = 'Més opcions';

  // Aparells
  static const canalsOcupats = 'Canals DMX ocupats';
  static const lliures = 'lliures';
  static const afegeixDispositiu = 'Afegeix un aparell';
  static const capDispositiu =
      'Encara no hi ha cap aparell. Afegeix el primer.';
  static const maximDispositius = 'L’EVO ja té 32 aparells, que és el màxim.';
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
  static const treu = 'Treu l’aparell';
  static const treuLo = 'Treu-lo';
  static String treure(String nom) => 'Vols treure «$nom»?';
  static String treureDetall(int a, int b) =>
      'Se n’esborraran els llums i els seus colors a totes les escenes '
      '(${canals(a, b)}). Els altres aparells no es toquen.';
  static String tret(String nom) => '«$nom» tret.';
  static const prova = 'Prova';
  static const provant = 'Provant…';
  static const triaColor =
      'Encara no fa llum: li falta un color. Toca el cercle per triar-lo.';
  static const senseElements = 'Aquest aparell no té cap llum.';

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
  static const afegint = 'Afegint l’aparell…';
  static const canviant = 'Canviant…';
  static const traient = 'Traient l’aparell…';
  static const separant = 'Separant…';
  static const ajuntant = 'Ajuntant…';
  static const afegintEscena = 'Afegint l’escena…';
  static const traientEscena = 'Traient l’escena…';
}
