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

## `V87=n|e`: prova d'un element (pas 2)
- Posa a 255 la intensitat i els colors durant 3 s, amb E a 0 i les X com estiguin.
- Només canvia el que surt pel DMX. El temps el compta l'EVO.
- `V87=0` l'apaga abans. Error: `ERROR|element`. El firmware passa a 3.1.0.
- Amb un firmware anterior, l'app amaga «Prova».
- Es prova al PC i s'ensenyen els resultats abans de carregar-lo.

## `V88`: cicle (pas 4)
- `V88=?`: estat, fase, temps de la fase i del cicle en dècimes, i què fa en acabar.
- `V88=1`, `2` i `0`: engega, pausa i atura.
- `V88=final|1` torna a començar i `V88=final|2` espera el polsador. Ho desa sense engegar ni aturar res.

## Velocitat de la connexió
- Mesurat al Note10+ el 28/12/2026: 2 dispositius, 10 elements i 2 escenes, 61 missatges, 6,1 s. Android parla amb l'EVO cada 49 ms i cada missatge gasta dos torns.
- `comunicacio/connexio_rapida.dart`: es demana mentre es llegeix. **Pas 3: demanar-la també mentre la pantalla d'Escenes és oberta**, perquè el llum segueixi el dit. Si no es concedeix, tot va igual però més lent.

## Lectura per escenes (pas 2)
- Missatge nou que dona una escena de cop. S'ensenya a en Xavier abans de fer-lo.
- La resposta va en trossos de mida limitada, i cadascun diu de quina escena i dispositiu és. Cal comprovar que no es perd res quan l'EVO n'envia molts de seguits.
- L'app s'obre quan té els dispositius, els elements i la primera escena; la resta es llegeix per darrere. Si s'obre una escena que encara no hi és, es llegeix primer.

## Lletra Poppins
- Va dins de l'app (`assets/fonts/`, amb la llicència OFL) i la fan servir les pantalles v3 (`comu/tema.dart`).
- Les pantalles One i EVO v2 no s'han tocat: es veuen com a l'app de la Store.

## Pendent per a la propera versió de la v2 (a `main`)
- **La lletra Poppins no es carrega.** Comprovat el 28/12/2026 a la 2.4.1 de la Store: `google_fonts` l'ha de baixar d'internet, però el paquet no té el permís `INTERNET` ni porta la lletra a dins. Surt la lletra del sistema.
- Correcció proposada: incloure-la dins de l'app, sense demanar permís d'internet. Poppins és més ampla: cal repassar que cap text no quedi tallat.
- Es corregeix a `main` i després es porta a `v3` amb un merge.
