# Gràfic del cicle: un rengle per llum

Encàrrec d'en Xavier, 31/12/2026. Substitueix el punt 3 («Cicle: línies de nivell») d'ENCARREC_NAVEGACIO.md. Només a la branca v3 de l'app. No toquis main ni el firmware.

`grafic_cicle.png` és com es veu. `GraficCicle.dc.html` en té el codi (vista «arees»); els noms i els valors són d'exemple. Fes-ho amb widgets de Flutter.

## Què no agrada d'ara
Les franges pinten de negre un llum apagat, i el degradat no deixa veure quant puja o baixa.

## Com ha de ser
- Substitueix les franges de «Com canvia cada llum». La targeta d'Engega i «Quant dura» es queden com ara.
- Un rengle per llum, agrupats per aparell, amb el nom de l'aparell a sobre.
- **Alçada = intensitat**, de 0 a 100 %: el canal més alt del que surt pel DMX en aquell moment. Si l'aparell té canal d'intensitat real, compta-la.
- **Apagat = buit.** Mai negre. Si surt una mica de llum, que se'n vegi almenys un filet.
- **Pendents de debò:** recte si és lineal, corbat si és suau, vertical si és un salt, i amb l'inici i el final de cada transició. Fes servir la mateixa funció que ja feia les franges.
- **Omplert amb el color del llum sense la intensitat** (l'alçada ja la diu), que va canviant durant la transició. Un RGBW, amb el blanc barrejat, com el cercle d'Escenes. A sobre, una línia fina fosca, perquè els colors clars es vegin.
- Un llum que no s'encén en tot el cicle: rengle prim i buit, amb el nom en gris.
- A dalt, la barra amb els números d'escena. Les transicions, ombrejades a tots els rengles. A baix, els temps, sense trepitjar-se.
- Una sola ratlla discontínua travessa tots els rengles i marca on va el cicle.
- Sota cada nom, el percentatge en aquell moment.
- Amb el cicle aturat, tocar o arrossegar sobre el gràfic mou la ratlla i en canvia els percentatges. No envia res a l'EVO. No ha d'impedir desplaçar la pantalla amunt i avall.
- Amb el mòbil girat, el gràfic ocupa tota la pantalla i els noms es queden fixos.
- Ha d'anar fi amb 8 escenes i molts llums: calcula les formes només quan canvien les dades, no a cada pas de la ratlla.
- Per a lectors de pantalla, cada rengle diu el nom i el percentatge.
- Més endavant hi aniran els events, com a rengles a sota i amb el mateix temps. No els facis ara, però que s'hi puguin afegir.

## Botons més petits
- A Paràmetres, Eines i les fitxes d'aparell: botons de l'amplada del text, alineats a la dreta, de 40 dp d'alt a la vista i 48 dp de zona per tocar.
- A Nom Bluetooth i PIN, el botó va a la dreta de la casella, a la mateixa línia. Si amb la lletra gran no hi cap, passa a sota.
- Es queden com ara els del Menú Principal, Configuració, i Engega i Atura del Cicle.
- La mida, en un sol lloc dels estils.

## Proves
- El que pinta el gràfic ha de ser igual que el que treu l'EVO simulat, en molts instants, amb les quatre corbes, salts i un aparell amb canal d'intensitat. Si no coincideix, digues-m'ho.
- Captures noves de les pantalles que canvien, també amb el mòbil girat, i la pàgina de GitHub actualitzada.
- Tot pujat a la branca v3 i «ARDMX v3 prova» instal·lada al Note10+. Després, atura't.
