# App ARDMX v3: primera versió

Encàrrec d'en Xavier, 28/12/2026. L'objectiu és tenir aviat una versió per provar al Note10+ amb l'EVO de taller. La usabilitat s'anirà adaptant després de provar-la: fes-la fàcil de canviar.

## On es treballa
- App: `C:\ARDMX\ardmx_app-v3`, branca `v3`. Codi nou a `apps/ardmx/lib/features/v3/`.
- Firmware: `C:\ARDMX\ardmx4-evo-firmware-v3`, branca `v3`. És la font bona dels missatges V79 a V85: llegeix-los al codi, no els suposis d'aquest text.
- No toquis `main` de cap repositori, ni les pantalles de l'One v1, l'One v2 o l'EVO v2.

## Com es treballa
Per passos. **Al final de cada pas, atura't** i ensenya'm què hi ha i què he de provar.

0. **Pla.** Escriu-me'l i no toquis codi fins que l'aprovi.
1. **Base:** comunicació, model de dades i proves. Sense pantalles.
2. **Xarxa.**
3. **Escenes**, amb la transició de cada element.
4. **Cicle.**

## La idea de base
Sempre es configura **un element, en una escena**: els seus atributs (color, intensitat, blanc) i, si canvia cap a l'escena següent, la seva transició.

L'app parla de dispositius, elements i atributs. L'EVO els converteix en canals.

## Disseny
- `disseny/` té el codi de cada pantalla (textos, mides i colors) i `imatges/` com es veuen. Els noms i valors que hi surten són d'exemple.
- `Main`, `Afegir`, `Nou` i `Dispositiu` són la Xarxa al mòbil; `Panell` i `Sortides`, a la tauleta. `Escenes` i `Cicle` serveixen per als dos.
- No copiïs l'HTML: fes-ho amb widgets de Flutter i el tema actual de l'app (Poppins, morat #5E35B1).
- **Mòbil:** menú a sota i una pantalla cada vegada. **Tauleta:** menú al costat, amb la llista i el detall junts. Decideix-ho per l'amplada de la finestra, no pel tipus d'aparell.
- Més endavant ha d'anar també al navegador d'un PC. No la compilis per a web ara, però no hi posis res a les pantalles que ho impedeixi: el Bluetooth i els fitxers, darrere d'una capa pròpia.
- Botons de 48 dp com a mínim, i text que es pugui engrandir sense trencar la pantalla.

## Pas 1. Base
- Si V64 diu ARDMX_EVO amb firmware 3 o més, obre les pantalles v3. Si no, tot com ara. Fes-ne proves.
- **Un missatge cada vegada:** s'envia, s'espera la resposta que correspon (número de missatge i, si n'hi ha, dispositiu, element i escena) i després el següent. Amb temps límit i reintents. La cua de l'EVO és de 8 trossos i el que no hi cap es perd sense avís.
- Un `ERROR|motiu` s'ensenya amb paraules normals i la pantalla torna al valor que té l'EVO.
- **Controls lliscants:** mentre s'arrosseguen, un sol missatge pendent per element, i sempre s'acaba enviant l'últim valor.
- En connectar, llegeix-ho tot de l'EVO. L'EVO és qui mana: l'app no en guarda una versió pròpia que pugui ser diferent.
- Si es talla la connexió, digues-ho clarament i no deixis canviar res fins que torni.
- Proves automàtiques contra un EVO simulat que respongui com el firmware.
- **Perquè puguin conviure al mòbil,** la compilació de prova ha de tenir un altre identificador i el nom «ARDMX v3 prova». No ha de substituir l'app de la Play Store.

## Pas 2. Xarxa
- Llista de dispositius i barra de canals ocupats.
- Afegir: descodificador de 12 canals, focus RGBW de 4 o de 8 canals, i focus RGB de 3. El relé, el Media i «Descriu un altre aparell» encara no: no els ensenyis.
- Proposa la primera adreça lliure. Si trepitja un altre dispositiu, digues quin i no deixis continuar.
- Cada sortida del descodificador: tira RGB o 3 llums. En separar i ajuntar, el mateix ordre de missatges que a `prova_descodificador.html`. Avisa abans si es perdran noms.
- Focus de 8 canals: 1 intensitat, 2 vermell, 3 verd, 4 blau, 5 blanc, 6 estroboscopi, 7 i 8 no determinats. En afegir-lo, posa la intensitat a 255 a totes les escenes; si no, el llum no s'encén. La resta a 0. Comprova que V82 pot tractar dos atributs X en un mateix element; si no, fes servir V79.
- Canviar nom i adreça, i treure un dispositiu amb confirmació.
- Límits en bytes, no en lletres: element 15, dispositiu 24.
- **Prova:** encén un element uns segons. Avui no hi ha cap missatge que ho faci sense canviar les dades. Proposa'm al pla un missatge nou, petit, al firmware (p. ex. `V87=n|e`): l'encén, s'apaga sol al cap de 3 segons encara que es talli el Bluetooth, i no desa res. No facis servir V86, que és per als events.

## Pas 3. Escenes
- Triar una escena la mostra al pessebre (V85). Afegir-ne fins a 8, canviar-ne el nom i reduir-ne el nombre amb confirmació.
- Llista d'elements per dispositiu, cadascun amb la intensitat. El cercle ensenya el que surt: color per intensitat.
- En tocar-lo: roda de color, colors preparats, intensitat, i blanc si és RGBW. **La roda tria només el color; la foscor la posa sempre la intensitat.** Si hi ha canal d'intensitat real, es mou aquell; si no, la virtual (atribut I de V82). A l'usuari li ha de semblar igual.
- Els altres atributs (estroboscopi, no determinats) i els valors que surten al DMX, a «Més opcions».
- Transició cap a l'escena següent (V83): Lineal, In suau, Out suau o Salt, començament i final en segons, i la franja de color calculada amb les mateixes fórmules que el firmware. Amb Salt, un sol control. Si l'element està igual a les dues escenes, «No canvia».
- Compte amb els números de cada corba: agafa'ls del firmware.

## Pas 4. Cicle
- Engegar, pausar, aturar, fase actual i temps, llegits de l'EVO.
- Franges de color de tots els elements, amb la transició real de cadascun.
- Durada de cada escena i transició en dècimes de segon, amb botons i escrivint-la.
- En acabar: torna a començar o espera el polsador.
- Entrar a editar una escena atura el cicle: avisa'n.

## Encara no
Events, música, Media, relés, còpies, i catàleg des de la web.
