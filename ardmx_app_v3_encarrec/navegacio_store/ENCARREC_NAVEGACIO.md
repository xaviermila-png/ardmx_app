# App v3: navegació com la de la Store i gràfic de línies

Encàrrec d'en Xavier, 30/12/2026. Substitueix la navegació del pas 4 (`3769824`). Els colors i l'estil es queden com ara.

## On es treballa
- Només `C:\ARDMX\ardmx_app-v3`, branca `v3`. No toquis `main` ni les pantalles de l'One v1, l'One v2 o l'EVO v2. No facis cap merge.
- No hauria de caldre tocar el firmware (3.2.0). Si trobes que sí, digues-ho al pla i no el toquis.
- `disseny/` té el codi de cada pantalla (textos, mides, colors) i `imatges/` com es veuen. Els noms i els valors són d'exemple. No copiïs l'HTML: fes-ho amb widgets de Flutter.
- La referència és el menú principal de l'EVO a l'app de la Store: `features/main_menu/widgets/dial_selector.dart`, `cycle_progress_bar.dart` i la pantalla del menú principal de l'EVO. Ha de semblar la mateixa app.

## 1. Menú Principal (en connectar)
Substitueix la pantalla Pessebre. Desapareixen el menú de sota (mòbil) i el del costat (tauleta).
- Barra: Enrere, «Menú Principal», Sortir i l'estat del Bluetooth, amb el mateix comportament que a la Store.
- Nom del pessebre i, en gran, què fa: «Automàtic», «Manual» o «Escena 3 Nit».
- A sota, segons què faci:
  - Automàtic, o Manual amb la volta en marxa: barra del cicle amb temps, fase i total.
  - Manual esperant: «Espera que algú premi el polsador.» i el botó «Engega ara».
  - Escena fixa: «Es queda sempre en aquesta escena.»
- Botons d'escena amb número i nom, 4 per fila i fins a 8. Només les escenes que hi ha.
- Fila de sota: Automàtic, Manual i Configuració.
- Missatges: escena = `V88=final|3|escena`, Automàtic = `V88=final|1`, Manual = `V88=final|2`. Queda desat a l'EVO, i és el que farà en tornar el corrent. El botó marcat surt sempre del que diu l'EVO (`V88=?`), no del que s'ha premut.
- Amb una sola escena, Automàtic i Manual desactivats, com a la Store.
- Cançó i volum a baix, com a la Store, només si amb el firmware 3.2.0 funcionen. Mira-ho al codi i digues-m'ho al pla. Si no, no els ensenyis encara.

## 2. Configuració
- El botó obre una pantalla pròpia amb botons grans: Escenes, Cicle, Aparells, Eines i Paràmetres.
- «Xarxa» passa a dir-se «Aparells» a tot arreu.
- Text: «Mentre configures, el pessebre queda aturat. En tornar enrere, segueix en Automàtic» (o Manual, o Escena 3 Nit).
- En entrar-hi, el pessebre queda aturat i en mode de configurar. En tornar al Menú Principal, `V88=desat`. Mira al firmware com s'entra a configurar i proposa-ho al pla. Moure's entre les pantalles de Configuració no n'ha de sortir.
- Si l'app es tanca o es talla el Bluetooth mentre es configura, l'EVO ja torna sol al cap de 5 minuts. En tornar a connectar, si `V88=?` diu que encara s'està configurant, obre Configuració.
- Cada pantalla de dins té fletxa enrere cap a Configuració, i el botó enrere d'Android fa el mateix.
- Ja no cal preguntar si es torna a engegar el cicle en sortir d'Escenes: ho fa el Menú Principal.
- **Eines i Paràmetres:** digues-me al pla què hi ha a les de la Store i què funciona ja amb un EVO v3 (nom Bluetooth, PIN, còpies...). No posis cap botó que no faci res: si una de les dues queda buida, no l'ensenyis encara.

## 3. Cicle: línies de nivell
Substitueix les franges de color per un gràfic de línies com el de la Simulació de la Store (`features/simulacio/widgets/cycle_chart_painter.dart`; aprofita'n el que puguis).
- Una línia per element, amb la seva intensitat de 0 a 100 %: el canal més alt del que surt en aquell moment. Si l'aparell té canal d'intensitat real, compta'l també.
- Un aparell cada vegada, triat amb els botons de sobre del gràfic.
- «Tots els canals»: una línia per canal, de 0 a 255, com a la Store.
- La corba, l'inici i el final de cada transició, amb les mateixes fórmules que el firmware. Fes servir la funció que ja feia les franges, no una de nova.
- Transicions ombrejades, i a sobre la barra amb els números d'escena. Els temps de sota no s'han de trepitjar: si no hi caben, amaga'n.
- Una ratlla discontínua marca on va el cicle.
- A sota, la llegenda: color, nom i nivell en aquell moment. Tocar un nom amaga o ensenya la línia.
- Amb el cicle aturat, tocar o arrossegar sobre el gràfic ensenya els nivells d'aquell segon. Només ho mostra l'app: no envia res a l'EVO.
- Amb el mòbil girat, el gràfic ocupa tota la pantalla, com la Simulació de la Store.
- «Quant dura» es queda a sota, com ara. «Quan s'acaba» desapareix: ara es tria al Menú Principal.
- Les línies s'han de distingir bé sobre fons blanc.

## 4. Es queda igual
- L'interior d'Escenes (llista, roda de color, intensitat i transició, amb la seva franja de color) i el d'Aparells, també l'entrada al control d'un llum des de l'aparell.
- A la tauleta, la llista i el detall junts a Escenes i Aparells. El Menú Principal i Configuració, centrats i sense estirar els botons.

## Com es treballa
0. **Pla** curt, sense tocar codi, amb les respostes a: cançó i volum, com s'entra a configurar, i Eines i Paràmetres. Espera que l'aprovi.
1. **Navegació** (punts 1 i 2). Atura't, instal·la-la al Note10+ com a «ARDMX v3 prova» i digues-me què he de provar.
2. **Gràfic** (punt 3). Atura't igual.

A cada pas: totes les proves superades, proves noves del que canvia, captures de mòbil i tauleta a `captures/`, i el codi desat i pujat a la branca `v3`.
