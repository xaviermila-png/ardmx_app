# Pla aprovat de l'app v3

Aprovat per en Xavier el 28/12/2026. Complementa `ENCARREC_APP_V3.md`.
S'atura al final de cada pas, i el commit es fa quan en Xavier ho ha provat.

## Decisions
- Missatge nou `V87` (pas 2) i `V88` (pas 4) al firmware, descrits a sota.
- En connectar es llegeixen només les escenes actives. Les altres, quan s'afegeixen.
- Tema clar sempre a les pantalles v3.
- La compilació per defecte de la branca `v3` és «ARDMX v3 prova» (`com.xaviermila.ardmx.v3prova`). La de la Store és `--flavor botiga`.

## Afegits d'en Xavier
1. **Mòbil girat:** llista i detall junts només si hi ha prou amplada i també prou alçada (`comu/mides.dart`).
2. **PIN:** funciona com sempre, també en tornar a connectar.
3. **Firmware 3 sense `escenes_max` a V64:** no obre res i diu que cal actualitzar l'EVO.
4. **Pas 3, afegir una escena:** triar entre «Copia l'escena anterior» i «Comença en negre». Normalment voldrà copiar i retocar.
5. **Passos 3 i 4:** si el cicle estava engegat en entrar a Escenes, en sortir-ne o en desconnectar s'ofereix tornar-lo a engegar.

## Què cal saber del firmware
- V82 no pot escriure dues X d'un mateix element: sempre canvia la primera. Les X van per V79.
- V83 desa percentatges sencers. Corbes: 0 lineal, 1 salt, 2 in suau, 3 out suau.
- `ERROR|motiu` no diu de quin missatge és: vegeu `comunicacio/cua_missatges.dart`.
- Afegir un dispositiu no buida els canals: els elements nous agafen els valors que ja hi havia.

## `V87=n|e`: prova d'un element (pas 2, fet al firmware 3.1.0)
- Respon `n|e|30` (3 segons, en dècimes). El llum fa tres pampallugues de mig segon i mig segon.
- Comença pel contrari del que es veu: si és fosc, primer s'encén; si ja és molt encès, primer s'apaga.
- Només tapa el valor just abans d'enviar-lo pel DMX. El cicle no s'atura, i en acabar surt el valor que toqui en aquell moment.
- Només n'hi ha una alhora: una de nova acaba l'anterior. `V87=0` l'atura.
- Errors: `ERROR|camps`, `dispositiu`, `element` o `atribut`. L'app no la reintenta sola.
- Amb un firmware anterior al 3.1.0, l'app amaga «Prova».
- **No s'ha de fer servir en relés, motors ni màquines de fum.** Quan s'afegeixin a l'app, caldrà pensar una altra «Prova».

## `V88`: què fa el pessebre i cicle (firmware 3.2.0, fet i provat a la placa el 30/12/2026)
- `V88=?`: `estat|fase|temps_fase|temps_cicle|total|final|escena_fixa|configurant`, temps en dècimes.
  Estat: 0 aturat, 1 engegat, 2 en pausa, 3 esperant el polsador. Final: 1 automàtic, 2 polsador, 3 escena fixa, 0 no triat.
- `V88=final|1`, `final|2` i `final|3|escena`: trien i desen què fa. És el que fa en tornar el corrent. L'escena fixa atura el cicle i s'ensenya; els altres dos no engeguen ni aturen res.
- `V88=1`, `2` i `0`: engega, pausa i atura. Amb una escena fixa és una prova, i en aturar hi torna.
- `V88=desat`: surt de configurar (V85) i fa el que hi ha desat. L'EVO ho fa sol si passen 5 minuts sense connexió.
- Amb una sola escena, engegar o triar un cicle dona `ERROR|escenes`.

## Velocitat de la connexió
- Mesurat al Note10+ el 28/12/2026: 2 dispositius, 10 elements i 2 escenes, 61 missatges, 6,1 s. Android parla amb l'EVO cada 49 ms i cada missatge gasta dos torns.
- `comunicacio/connexio_rapida.dart`: es demana mentre es llegeix. **Pas 3: demanar-la també mentre la pantalla d'Escenes és oberta**, perquè el llum segueixi el dit. Si no es concedeix, tot va igual però més lent.

## Lectura per escenes (pas 2, feta)
- `V89=escena|dispositiu|des_de` respon `escena|dispositiu|des_de|segueix|llargada|e:valors:corba,inici,final|…`, amb 240 bytes com a màxim.
- L'app demana els trossos d'un en un. Cada tros diu de quina escena i dispositiu és, i la llargada permet saber si ha arribat sencer; si no, es torna a demanar.
- Dona el color i la intensitat desats, no el que surt pel DMX.
- L'app s'obre quan té els dispositius, els elements i la primera escena; la resta es llegeix per darrere. Si s'obre una escena que encara no hi és, es llegeix primer.

## Escenes (pas 3, fet i provat amb l'EVO el 30/12/2026)
- **Dues entrades al mateix control** (`escenes/control_element.dart`): des d'Escenes i des del cercle de cada llum a la fitxa del dispositiu.
- **Llista:** un cercle amb el color que surt i la intensitat de cada llum. La roda només tria el color; la foscor la posa la intensitat.
- **Més opcions:** estrobo, canals sense determinar i els valors que surten pel DMX.
- **Transició:** la franja fa servir els mateixos càlculs enters que el firmware (`dades/corbes.dart`), comparats amb 20.000 punts del firmware executat al PC (`test/v3/firmware/genera_corbes.py`).
- **Afegir una escena:** copia l'anterior, comença en negre, o recupera la que es va treure (si l'EVO encara la guarda). L'escena s'omple abans d'afegir-la: si es talla a mitges, no s'ha afegit.
- La connexió ràpida es manté mentre es configura una escena, des de totes dues entrades.

## Navegació com la de la Store (pas 1 de `navegacio_store/`, fet; pendent de provar amb l'EVO)
Substitueix la secció Pessebre, el menú de quatre seccions i els avisos en entrar i sortir d'Escenes.
- **Menú Principal** (`menu/`): és el que s'obre. Mirar-lo no canvia res. El botó marcat surt del que diu `V88=?`. «Automàtic» també engega el cicle (`V88=final|1` i `V88=desat`); «Manual», una escena i Configuració l'aturen; Manual es queda esperant el polsador (`V88=final|2` i `V88=0`).
- **Configuració** (`configuracio/`): en entrar envia `V85` amb l'escena que es veu, i en tornar al menú, `V88=desat`. Moure's per dins no surt de configurar.
- **En connectar**, si l'EVO ja configurava, s'obre Configuració.
- **Cicle:** engegar-lo deixa de configurar; en aturar-lo, en acabar la volta o en sortir de la pantalla es torna a enviar `V85`.
- **Enrere** al menú torna a la pantalla de connexió sense desconnectar; **Sortir** desconnecta i tanca l'app. Com a la Store.
- **Eines:** copiar (colors i intensitats) i bescanviar (també els noms) dues escenes. Durades i transicions no es toquen.
- **Paràmetres:** noms, descripció, cançó, PIN i reset. La cançó i el reset només s'atenen configurant i amb `V50=4`.
- **Firmware mínim: 3.2.0.** Amb un 3.0 o 3.1 es demana actualitzar.
- **Temps i durades:** com abans (`cicle/temps_cicle.dart`, `cicle/quant_dura.dart`).

## EVO de prova, sense aparell (fet el 30/12/2026)
- **Un sol simulador:** `simulador/evo_simulat.dart`, el mateix de les proves automàtiques. El rellotge és un paràmetre: el del mòbil a l'app; a les proves, el posen elles.
- **Només a l'app de prova:** `main.dart` l'hi afegeix segons el *flavor*, amb una constant. A la `botiga` no es compila; comprovat buscant els textos dins del binari.
- `bluetooth_prova.dart` és el servei de Bluetooth de sempre amb un aparell més. `core/bluetooth` no s'ha tocat.
- **Comparació amb el firmware:** `test/v3/firmware/genera_temps.py` executa el firmware al PC amb ordres a l'atzar mentre passa el temps, i `firmware_test.dart` exigeix el mateix DMX a cada instant. S'ha de tornar a generar si canvia el firmware.
- **Vist al firmware 3.2.0, sense corregir:** en Manual, quan el cicle acaba i espera el polsador, l'EVO pot recordar com a activa una altra escena que l'1 (la que es configurava). Si llavors es canvia un aparell o un valor sense tornar a configurar, els canals 1 a 3 poden ensenyar aquella escena. L'app v3 sempre configura abans de canviar res, i no hi hauria d'arribar. El simulador ho fa igual.
- **Corregit a l'app:** després de canviar el nom Bluetooth, «Torna a connectar» no podia funcionar, perquè el servei ja havia oblidat l'adreça.

## Gràfic del cicle (fet el 31/12/2026)
- Substitueix les línies de nivell: vegeu `grafic_cicle/ENCARREC_GRAFIC.md`.
- `cicle/forma_llum.dart` calcula la silueta i els valors a cada instant, amb els mateixos enters que el firmware, només quan canvien les dades. `cicle/grafic_cicle.dart` la dibuixa. `test/v3/grafic_test.dart` la compara amb el DMX de l'EVO simulat.
- **Filet:** una escena amb molt poca llum es dibuixa de 2,5 dp d'alt com a mínim, encara que li'n toquin menys.
- **Events, més endavant:** el gràfic pinta grups de rengles (`GrupRengles`), i no només llums. Els events en poden ser un grup més.

## Exportar i importar (fet el 31/12/2026)
- `dades/copia.dart`: format JSON propi (`ardmx-evo-v3`, versió 1), validació, lectura i escriptura. Sense canvis al firmware.
- **Importar** fa el reset de fàbrica (V41 i V42) i després ho escriu tot. Així no queden valors en canals que no són de cap aparell.
- Al final es rellegeix tot i es compara amb el fitxer.
- Si al fitxer no s'havia triat què fa el pessebre, l'EVO conserva el que tenia: no pot tornar a «no triat».
- Comprovat amb el firmware 3.2.1 executat al PC, amb els mateixos missatges que envia l'app: cap error, i les mateixes respostes que el simulador, també després de reiniciar. Falta provar-ho a la placa.
- El simulador ara desa els sons i canals programats (V77), però no els fa sonar.

### Falta
- Més endavant: events (sons i canals a un segon concret). Els que hi hagi continuen funcionant.

## Lletra Poppins
- Va dins de l'app (`assets/fonts/`, amb la llicència OFL) i la fan servir les pantalles v3 (`comu/tema.dart`).
- Les pantalles One i EVO v2 no s'han tocat: es veuen com a l'app de la Store.

## Pendent per a la propera versió de la v2 (a `main`)
- **La lletra Poppins no es carrega.** Comprovat el 28/12/2026 a la 2.4.1 de la Store: `google_fonts` l'ha de baixar d'internet, però el paquet no té el permís `INTERNET` ni porta la lletra a dins. Surt la lletra del sistema.
- Correcció proposada: incloure-la dins de l'app, sense demanar permís d'internet. Poppins és més ampla: cal repassar que cap text no quedi tallat.
- Es corregeix a `main` i després es porta a `v3` amb un merge.
- **Posar un PIN pot deixar l'app sense resposta.** Vist al codi, no provat: després de `V74` l'EVO no contesta res fins que rep `V73=pin`, i l'app v2 no l'envia. Caldria tornar a connectar. A la v3 ja s'envia.
