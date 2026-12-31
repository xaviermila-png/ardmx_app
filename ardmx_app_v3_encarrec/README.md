# App ARDMX v3: les pantalles

Com és ara l'app v3 per a l'**ARDMX EVO**, pantalla per pantalla. Encara és una versió de prova: la publicada és la 2.4.1, a la branca `main`.

- **Estat:** 30 de desembre de 2026. Cal el firmware 3.2.0.
- **Les captures** es fan soles amb un EVO simulat i un pessebre d'exemple, «Cova dels pastors». Toca'n una per veure-la gran.
- **Per comentar-ne una**, digues-ne el número: «a la 11, …». El número és el mateix al mòbil i a la tauleta.

**Contingut:** [Mapa](#mapa) · [Menú Principal](#menú-principal) · [Configuració](#configuració) · [Escenes](#escenes) · [Cicle](#cicle) · [Aparells](#aparells) · [Eines](#eines) · [Paràmetres](#paràmetres) · [Connexió](#connexió) · [EVO de prova](#evo-de-prova-sense-aparell) · [Què falta](#què-falta) · [Canvis](#canvis)

## Mapa

```mermaid
flowchart TD
  C[Connexió] --> M[Menú Principal]
  M --> F[Configuració]
  F --> E[Escenes]
  F --> I[Cicle]
  F --> A[Aparells]
  F --> N[Eines]
  F --> P[Paràmetres]
  E --> L[Color, intensitat i transició d'un llum]
  A --> L
```

Al Menú Principal es tria què fa el pessebre cada dia. A Configuració es prepara, i mentrestant el pessebre queda aturat.

## Menú Principal

És el que s'obre en connectar. Obrir-lo no canvia res del que fa el pessebre.

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_1_menu_sense_triar.png"><img src="captures/mobil_1_menu_sense_triar.png" width="230" alt="Encara sense triar"></a><br><b>1</b> · Encara sense triar</td>
<td align="center" valign="top"><a href="captures/mobil_2_menu_automatic.png"><img src="captures/mobil_2_menu_automatic.png" width="230" alt="Automàtic"></a><br><b>2</b> · Automàtic</td>
<td align="center" valign="top"><a href="captures/mobil_3_menu_manual.png"><img src="captures/mobil_3_menu_manual.png" width="230" alt="Manual"></a><br><b>3</b> · Manual</td>
<td align="center" valign="top"><a href="captures/mobil_4_menu_escena.png"><img src="captures/mobil_4_menu_escena.png" width="230" alt="Una escena fixa"></a><br><b>4</b> · Una escena fixa</td>
</tr></table>

| Botó | Què fa el pessebre |
|---|---|
| **Una escena** | Atura el cicle i ensenya sempre aquella escena |
| **Automàtic** | Engega el cicle, que es va repetint |
| **Manual** | Atura el cicle i espera que algú premi el polsador, o «Engega ara» |
| **Configuració** | Atura el cicle a l'escena que es veu |

- El botó marcat és el que l'EVO té desat, i és el que farà quan li torni el corrent.
- Amb una sola escena, Automàtic i Manual no es poden triar.
- El volum es canvia aquí. La cançó es tria a Paràmetres.
- **Enrere** torna a la pantalla de connexió sense desconnectar. **Sortir** desconnecta i tanca l'app.

<details><summary>A la tauleta</summary>

<p><a href="captures/tauleta_2_menu_automatic.png"><img src="captures/tauleta_2_menu_automatic.png" width="700" alt="Automàtic, a la tauleta"></a><br><b>2</b> · Automàtic</p>
<p><a href="captures/tauleta_3_menu_manual.png"><img src="captures/tauleta_3_menu_manual.png" width="700" alt="Manual, a la tauleta"></a><br><b>3</b> · Manual</p>

</details>

## Configuració

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_5_configuracio.png"><img src="captures/mobil_5_configuracio.png" width="230" alt="Configuració"></a><br><b>5</b> · Configuració</td>
</tr></table>

- Mentre s'és aquí dins, el pessebre no es mou.
- En tornar al Menú Principal, segueix amb el que hi havia triat, sense preguntar res.
- Si es talla la connexió i passen 5 minuts sense que ningú es connecti, l'EVO hi torna tot sol.

<details><summary>A la tauleta</summary>

<p><a href="captures/tauleta_5_configuracio.png"><img src="captures/tauleta_5_configuracio.png" width="700" alt="Configuració, a la tauleta"></a><br><b>5</b> · Configuració</p>

</details>

## Escenes

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_11_escenes.png"><img src="captures/mobil_11_escenes.png" width="230" alt="Els llums d’una escena"></a><br><b>11</b> · Els llums d’una escena</td>
<td align="center" valign="top"><a href="captures/mobil_12_control.png"><img src="captures/mobil_12_control.png" width="230" alt="El color d’un llum"></a><br><b>12</b> · El color d’un llum</td>
<td align="center" valign="top"><a href="captures/mobil_27_transicio.png"><img src="captures/mobil_27_transicio.png" width="230" alt="La seva transició"></a><br><b>27</b> · La seva transició</td>
<td align="center" valign="top"><a href="captures/mobil_13_afegeix_escena.png"><img src="captures/mobil_13_afegeix_escena.png" width="230" alt="Afegir una escena"></a><br><b>13</b> · Afegir una escena</td>
</tr></table>

- Triar una escena l'ensenya al pessebre, i cada canvi es veu als llums a l'instant.
- La intensitat es mou a la mateixa llista. El cercle obre el color i la transició.
- La roda només tria el color; la foscor la posa sempre la intensitat.
- **Transició:** com es passa a l'escena següent (Lineal, In suau, Out suau o Salt) i en quin moment comença i acaba.
- D'1 a 8 escenes. En afegir-ne una, es copia l'anterior o es comença en negre. Si se'n treu una, es pot recuperar.

<details><summary>A la tauleta</summary>

<p><a href="captures/tauleta_11_escenes.png"><img src="captures/tauleta_11_escenes.png" width="700" alt="Llista i detall junts, a la tauleta"></a><br><b>11</b> · Llista i detall junts</p>
<p><a href="captures/tauleta_12_control.png"><img src="captures/tauleta_12_control.png" width="700" alt="Una tira RGB, a la tauleta"></a><br><b>12</b> · Una tira RGB</p>

</details>

## Cicle

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_9_cicle_aturat.png"><img src="captures/mobil_9_cicle_aturat.png" width="230" alt="Aturat"></a><br><b>9</b> · Aturat</td>
<td align="center" valign="top"><a href="captures/mobil_10_cicle_en_marxa.png"><img src="captures/mobil_10_cicle_en_marxa.png" width="230" alt="En marxa"></a><br><b>10</b> · En marxa</td>
<td align="center" valign="top"><a href="captures/mobil_33_grafic.png"><img src="captures/mobil_33_grafic.png" width="230" alt="El gràfic sencer"></a><br><b>33</b> · El gràfic sencer</td>
<td align="center" valign="top"><a href="captures/mobil_28_quant_dura.png"><img src="captures/mobil_28_quant_dura.png" width="230" alt="Canviar quant dura una part"></a><br><b>28</b> · Canviar quant dura</td>
<td align="center" valign="top"><a href="captures/mobil_29_escriu_durada.png"><img src="captures/mobil_29_escriu_durada.png" width="230" alt="Escriure una durada"></a><br><b>29</b> · Escriure una durada</td>
</tr></table>

- Aquí el cicle és una **prova**: en aturar-lo o sortir-ne, es torna a configurar.
- **Com canvia cada llum:** un rengle per llum, agrupats per aparell. L'alçada és la intensitat i el color és el del llum; buit vol dir apagat. Les transicions són ombrejades.
- La ratlla discontínua marca on va el cicle, i sota cada nom hi ha el percentatge en aquell moment. Amb el cicle aturat es pot moure amb el dit; no envia res a l'EVO.
- El botó del costat de l'hora **gira el gràfic de costat**, encara que el mòbil tingui el gir automàtic desactivat. Allà ocupa tota la pantalla, amb les dades més petites, i Engega i Atura són a dalt. Si hi ha més llums dels que hi caben, es desplacen; les escenes i els temps es queden fixos. Enrere la torna a posar dreta.
- **A la barra,** cada escena diu el número, quant dura i el nom que té, si hi cap; cada transició, quant dura.
- **Quant dura cada part:** es toca una escena o una transició de la barra i s'obre un menú a sota. Les fletxes passen a la part del costat, i tocant la durada es pot escriure. Van de 0,1 segons a 70 minuts per a tot el cicle.

<p><a href="captures/mobil_34_grafic_girat.png"><img src="captures/mobil_34_grafic_girat.png" width="700" alt="El gràfic amb el mòbil girat"></a><br><b>34</b> · Amb el mòbil girat</p>
<p><a href="captures/mobil_35_quant_dura_girat.png"><img src="captures/mobil_35_quant_dura_girat.png" width="700" alt="Canviar quant dura amb el mòbil girat"></a><br><b>35</b> · Canviar quant dura, amb el mòbil girat</p>

<details><summary>A la tauleta</summary>

<p><a href="captures/tauleta_10_cicle_en_marxa.png"><img src="captures/tauleta_10_cicle_en_marxa.png" width="700" alt="En marxa, a la tauleta"></a><br><b>10</b> · En marxa</p>

</details>

## Aparells

Abans es deia «Xarxa». Són els descodificadors i focus connectats a l'EVO per DMX.

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_14_aparells.png"><img src="captures/mobil_14_aparells.png" width="230" alt="La llista"></a><br><b>14</b> · La llista</td>
<td align="center" valign="top"><a href="captures/mobil_19_descodificador.png"><img src="captures/mobil_19_descodificador.png" width="230" alt="Un descodificador"></a><br><b>19</b> · Un descodificador</td>
<td align="center" valign="top"><a href="captures/mobil_25_focus.png"><img src="captures/mobil_25_focus.png" width="230" alt="Un focus"></a><br><b>25</b> · Un focus</td>
<td align="center" valign="top"><a href="captures/mobil_22_prova.png"><img src="captures/mobil_22_prova.png" width="230" alt="«Prova»"></a><br><b>22</b> · «Prova»</td>
</tr></table>

- Cada sortida del descodificador pot ser una **tira RGB** o **3 llums** separats, cadascun amb el seu nom.
- **Prova** fa pampallugues uns segons, per saber quin llum és.
- El cercle de cada llum obre el mateix control que a Escenes.

**Afegir-ne un**

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_15_quin_aparell.png"><img src="captures/mobil_15_quin_aparell.png" width="230" alt="Quin aparell"></a><br><b>15</b> · Quin aparell</td>
<td align="center" valign="top"><a href="captures/mobil_16_nou_descodificador.png"><img src="captures/mobil_16_nou_descodificador.png" width="230" alt="Descodificador"></a><br><b>16</b> · Descodificador</td>
<td align="center" valign="top"><a href="captures/mobil_17_adreca_ocupada.png"><img src="captures/mobil_17_adreca_ocupada.png" width="230" alt="Adreça ocupada"></a><br><b>17</b> · Adreça ocupada</td>
<td align="center" valign="top"><a href="captures/mobil_18_nou_focus.png"><img src="captures/mobil_18_nou_focus.png" width="230" alt="Focus"></a><br><b>18</b> · Focus</td>
</tr></table>

- Es proposa la primera adreça lliure, i es dibuixa com han d'estar els interruptors del descodificador.
- Si l'adreça trepitja un altre aparell, diu quin és i no deixa continuar.

**Canviar-lo**

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_20_separa.png"><img src="captures/mobil_20_separa.png" width="230" alt="Separar en 3 llums"></a><br><b>20</b> · Separar en 3 llums</td>
<td align="center" valign="top"><a href="captures/mobil_21_ajunta.png"><img src="captures/mobil_21_ajunta.png" width="230" alt="Ajuntar en una tira"></a><br><b>21</b> · Ajuntar en una tira</td>
<td align="center" valign="top"><a href="captures/mobil_23_canvia_adreca.png"><img src="captures/mobil_23_canvia_adreca.png" width="230" alt="Canviar l’adreça"></a><br><b>23</b> · Canviar l’adreça</td>
<td align="center" valign="top"><a href="captures/mobil_24_treu.png"><img src="captures/mobil_24_treu.png" width="230" alt="Treure’l"></a><br><b>24</b> · Treure’l</td>
</tr></table>

<details><summary>A la tauleta</summary>

<p><a href="captures/tauleta_14_aparells.png"><img src="captures/tauleta_14_aparells.png" width="700" alt="Llista i detall junts, a la tauleta"></a><br><b>14</b> · Llista i detall junts</p>
<p><a href="captures/tauleta_16_nou_descodificador.png"><img src="captures/tauleta_16_nou_descodificador.png" width="700" alt="Afegir un descodificador, a la tauleta"></a><br><b>16</b> · Afegir un descodificador</p>

</details>

## Eines

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_6_eines.png"><img src="captures/mobil_6_eines.png" width="230" alt="Eines"></a><br><b>6</b> · Eines</td>
</tr></table>

- **Copiar** passa els colors i les intensitats d'una escena a una altra.
- **Bescanviar** canvia de lloc els llums i els noms de dues escenes.
- En tots dos casos, les durades i les transicions es queden on són.
- **Exportar** desa en un fitxer tot el que hi ha a l'EVO: aparells, llums, les 8 escenes, temps, transicions, cançó, volum, què fa el pessebre i els sons i canals programats. El nom Bluetooth i el PIN no hi van.
- **Importar** comprova el fitxer sencer abans de tocar res, diu què hi ha i demana confirmació. Després esborra l'EVO, hi posa el del fitxer i el torna a llegir per comprovar que ha quedat igual.
- Si la importació es talla a mitges, l'EVO queda incomplet: cal tornar a connectar i repetir-la.
- Els fitxers de l'app de la Store no es poden importar, perquè no diuen quins aparells hi ha.

<details><summary>A la tauleta</summary>

<p><a href="captures/tauleta_6_eines.png"><img src="captures/tauleta_6_eines.png" width="700" alt="Eines, a la tauleta"></a><br><b>6</b> · Eines</p>

</details>

## Paràmetres

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_7_parametres.png"><img src="captures/mobil_7_parametres.png" width="230" alt="La part de dalt"></a><br><b>7</b> · La part de dalt</td>
<td align="center" valign="top"><a href="captures/mobil_8_parametres_final.png"><img src="captures/mobil_8_parametres_final.png" width="230" alt="La part de baix"></a><br><b>8</b> · La part de baix</td>
</tr></table>

- Canviar el nom Bluetooth reinicia l'EVO, i cal tornar a connectar.
- El reset de fàbrica ho esborra tot menys el nom Bluetooth, el PIN i l'opció triada al Menú Principal. Encara no es pot fer cap còpia abans.

<details><summary>A la tauleta</summary>

<p><a href="captures/tauleta_7_parametres.png"><img src="captures/tauleta_7_parametres.png" width="700" alt="Paràmetres, a la tauleta"></a><br><b>7</b> · Paràmetres</p>

</details>

## Connexió

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_26_connexio_tallada.png"><img src="captures/mobil_26_connexio_tallada.png" width="230" alt="Si es talla"></a><br><b>26</b> · Si es talla</td>
</tr></table>

Mentre no torna la connexió no es pot canviar res. En tornar, mana el que té l'EVO.

## EVO de prova, sense aparell

<table><tr>
<td align="center" valign="top"><a href="captures/mobil_30_connexio_evo_de_prova.png"><img src="captures/mobil_30_connexio_evo_de_prova.png" width="230" alt="El botó"></a><br><b>30</b> · El botó</td>
<td align="center" valign="top"><a href="captures/mobil_31_menu_evo_de_prova.png"><img src="captures/mobil_31_menu_evo_de_prova.png" width="230" alt="La franja"></a><br><b>31</b> · La franja</td>
<td align="center" valign="top"><a href="captures/mobil_32_veure_els_llums.png"><img src="captures/mobil_32_veure_els_llums.png" width="230" alt="Veure els llums"></a><br><b>32</b> · Veure els llums</td>
</tr></table>

Permet fer servir tota l'app sense cap EVO ni Bluetooth. **Només és a l'app de prova**: la que es publiqui no el portarà.

- Comença amb 2 descodificadors, 1 focus RGBW i 3 escenes. El que s'hi canvia es guarda al mòbil.
- La franja taronja hi és sempre, per no confondre'l amb un de debò.
- **Veure els llums** ensenya el que surt pel DMX simulat, no el que calcula la pantalla del Cicle. Mirar-ho no canvia res.
- **Prem el polsador** només engega el cicle en Manual i sense configurar, com el de debò.
- **Treu i torna el corrent** fa el que faria l'EVO en engegar-se, i talla la connexió.
- **Torna a l'exemple** esborra els canvis.
- El simulador calcula el mateix que el firmware 3.2.0, comparat instant a instant al PC. No fa música ni events, i no diu res de com va el Bluetooth.

<details><summary>A la tauleta</summary>

<p><a href="captures/tauleta_32_veure_els_llums.png"><img src="captures/tauleta_32_veure_els_llums.png" width="700" alt="Veure els llums, a la tauleta"></a><br><b>32</b> · Veure els llums</p>

</details>

## Què falta

- Provar d'exportar i importar amb un EVO de debò: de moment, només al PC.
- Sons i canals programats a un segon concret: de moment, només des de l'app de la Store.
- Provar-la amb el reproductor de música (DFPlayer) i amb un polsador de debò.

## Canvis

| Data | Què ha canviat |
|---|---|
| 31/12/2026 | Eines: exportar i importar tot el que hi ha a l'EVO |
| 31/12/2026 | Cicle: les durades es canvien tocant la barra; ja no hi ha la llista de sota |
| 31/12/2026 | Cicle: un botó gira el gràfic de costat, amb les dades més petites |
| 31/12/2026 | Cicle: gràfic nou, amb un rengle per llum, en lloc de les franges |
| 31/12/2026 | Botons més petits a Paràmetres, Eines i les fitxes d'aparell |
| 30/12/2026 | EVO de prova, per fer servir l'app sense cap aparell (només a l'app de prova) |
| 30/12/2026 | Triar Manual atura el cicle; abans acabava la volta |
| 30/12/2026 | Menú Principal i Configuració, com a l'app de la Store. «Xarxa» passa a dir-se «Aparells». Eines i Paràmetres noves |
| 30/12/2026 | Primera versió del Cicle, amb una franja per llum |
| 30/12/2026 | Escenes: color, intensitat i transició de cada llum |

Les captures s'actualitzen amb cada canvi. A [l'historial de la carpeta](https://github.com/xaviermila-png/ardmx_app/commits/v3/ardmx_app_v3_encarrec/captures), cada canvi ensenya la captura d'abans i la nova.

Les decisions tècniques són a [PLA.md](PLA.md).
