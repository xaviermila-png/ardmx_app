# Release notes — ARDMX (app)

Historial de versions pujades a Google Play Console, amb els canvis
funcionals reals de cada una (per documentar davant Google que cada
versió respon a feedback de testers). Format: `versionName+versionCode`.

## 2.4.1+7 — 2026-12-27

Respecte a la versió anterior pujada (2.4.0+6, 3 de novembre):

**Correccions**
- **Paràmetres** (EVO i One v2): en canviar el nombre d'escenes o de
  canals, l'app comprova que el controlador ha rebut el canvi, ho
  reintenta i avisa si no es pot confirmar. Abans podia mostrar un
  nombre diferent del que feia servir el controlador.
- **Barra del cicle**: el nom de la transició era incorrecte amb menys
  de 4 escenes actives.

## 2.4.0+6 — 2026-11-03

Respecte a la versió anterior pujada (2.3.0+5, 9 d'octubre):

**Novetats**
- **Eines**: nova funció per bescanviar els valors de dos escenes (a
  més de copiar-ne una sobre l'altra que ja hi havia) — útil per
  reordenar el cicle sense perdre cap valor. Als dos, text explícit
  que només es toquen els nivells, no les transicions.
- **Programació Cicles** (EVO i One v2): a més del "Acaba a" de
  sempre, ara també es pot editar directament la "Durada" de cada
  fase.

**Millores**
- Pantalla de connexió: el desplegable de controladors és ara una
  llista (fins a 3 de cop, amb scroll si n'hi ha més) — en un lloc amb
  diversos controladors a l'abast, el desplegable amagava que n'hi
  havia més d'un fins que es tocava. En desconnectar, l'escaneig
  comença abans, així els controladors propers apareixen més ràpid.

**Correccions**
- La importació d'una configuració exportada no aplicava els temps de
  cicle (el firmware només els processa mentre l'app li diu que està a
  la pantalla de Programació de Cicles).
- El menú de navegació sense connexió (mantenir premut el logo) portava
  sempre a l'ARDMX One v1 en lloc de la v2.

## 2.3.0+5 — 2026-10-09

**Primera publicació pública**, al canal de Producció de Google Play
(Espanya i Itàlia) — fins ara només havia estat a Prova interna/Prova
tancada.

Respecte a la versió anterior pujada (1.1.0+2, 20 de setembre):

**Millores**
- Pantalla **Programació Cicles** (ARDMX One v2 i EVO): controls de
  reproducció com a la Simulació — botó Play/Pausa i botó Stop, amb
  l'estat (Aturat / Reproduint / Pausa) al costat.
- Pantalla **Events** (ARDMX EVO): un event ja no es perdia si es
  sortia de la pantalla amb un camp encara en edició.
- Pantalla **Simulació**: els events amb canal es dibuixen com un pols
  al nivell forçat durant la seva durada, amb una icona de so i el
  número de pista quan n'hi ha.

## 1.1.0+2 — 2026-09-20

Respecte a la versió anterior pujada (1.0.0+1, 7 d'agost):

**Novetats**
- Pantalla **Events** (ARDMX EVO): programa fins a 10 accions (un so i/o
  un canal forçat a un valor concret, ara configurable — abans sempre
  255) en un moment determinat del cicle.
- Pantalla **Eines**: copiar tots els valors de canal d'una escena a
  una altra, i exportar/importar tota la configuració del dispositiu.
- Pantalla **Simulació**: gràfic de la corba de cada canal durant tot
  el cicle (ARDMX One v2 i EVO).
- Suport complet per l'**ARDMX One v2** (fins ara l'app només cobria
  l'EVO amb profunditat).
- **PIN de connexió** opcional, per evitar connectar-se sense voler al
  dispositiu d'un altre pessebrista a prop.

**Millores**
- Editor de transicions reescrit: cada canal té les seves 4 transicions
  pròpies (abans eren globals per a tots els canals).
- Disseny actualitzat a Material Design 3, amb millores d'accessibilitat.
- Correccions d'usabilitat: camps que es tallaven amb el teclat en
  pantalla, mides de sliders, navegació més consistent.

**Correccions d'estabilitat (trobades en proves amb testers)**
- Pèrdua d'una edició de canal en canviar d'escena o de grup de canals
  molt seguit (el canvi guanyava la cursa i sobreescrivia l'edició
  abans de desar-la).
- La pantalla RGB no aplicava els canvis de color fins tornar a la
  pantalla de Canals.
- Diverses respostes Bluetooth que arribaven desordenades es
  confonien entre elles (editor de transicions, canvis d'escena).
- El selector d'escenes de la pantalla Eines es desbordava amb el
  màxim de 4 escenes actives.

## 1.0.0+1 — 2026-08-07

Primera versió pujada a Prova interna i Prova tancada (Alfa).
