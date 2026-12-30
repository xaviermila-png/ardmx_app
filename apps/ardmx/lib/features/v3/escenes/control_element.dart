import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../dades/cataleg.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import 'llum.dart';
import 'peces_escenes.dart';
import 'tria_escena.dart';

/// El control d'un element a pantalla sencera, amb les escenes a dalt. És el
/// mateix des d'Escenes i des de la Xarxa.
class PaginaElement extends StatelessWidget {
  const PaginaElement(
    this.id, {
    super.key,
    required this.enrere,
    required this.onEnrere,
    this.capcalera,
  });

  final IdElement id;
  final String enrere;
  final VoidCallback onEnrere;
  final Widget? capcalera;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: MidesV3.ampladaMaxima),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(MidesV3.marge, 8, MidesV3.marge, 24),
        children: [
          ?capcalera,
          BotoEnrere(enrere, onPressed: onEnrere),
          const SizedBox(height: 8),
          const TriaEscena(),
          const SizedBox(height: 8),
          ControlElement(id),
        ],
      ),
    ),
  );
}

/// Color, intensitat i transició d'un element a l'escena que es veu.
class ControlElement extends ConsumerWidget {
  const ControlElement(this.id, {super.key});

  final IdElement id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    final control = ref.read(sessioEvoProvider.notifier);
    final e = sessio.estat.element(id);
    if (e == null) return const SizedBox();
    final aqui = (element: id, escena: sessio.escena);
    final v = sessio.valors(aqui);
    final finals = v?.finals(e);

    void posa(CanviValors canvi) =>
        intenta(context, sessio.estat, () => control.posaValors(aqui, canvi));

    return Targeta(
      marge: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.nomVisible,
                      style: EstilsV3.subtitol.copyWith(fontSize: 22),
                    ),
                    Text(_tipus(sessio.estat, e), style: EstilsV3.petit),
                    if (sessio.estat.dispositiu(id.dispositiu) case final d?)
                      Text(
                        TextosV3.canalsDmx([
                          for (final a in e.atributs) d.adreca + a.canal - 1,
                        ]),
                        style: EstilsV3.petit,
                      ),
                  ],
                ),
              ),
              SizedBox.square(
                dimension: 60,
                child: MostraColor(
                  key: const Key('surt'),
                  color: finals == null ? null : colorQueSurt(e, finals),
                  forma: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
          if (v == null)
            const Text(TextosV3.llegintEscena, style: EstilsV3.textFluix)
          else ...[
            ..._valors(e, v, posa),
            _MesOpcions(e, v, posa),
            const Divider(height: 1, color: ColorsV3.vora),
            _Transicio(e, finals!),
          ],
        ],
      ),
    );
  }

  static String _tipus(EstatEvo estat, ElementEvo e) {
    final d = estat.dispositiu(e.id.dispositiu);
    if (!e.atributs.any((a) => a.esDeColor)) return TextosV3.unSolLlum;
    final aparell = d?.aparell;
    if (aparell != null && !aparell.perSortides) return aparell.nomCurt;
    return e.teRgb ? TextosV3.tiraRgb : TextosV3.unSolLlum;
  }

  List<Widget> _valors(
    ElementEvo e,
    ValorsElement v,
    void Function(CanviValors) posa,
  ) {
    final gran = EstilsV3.nom.copyWith(fontSize: 16);
    Widget lliscant(String nom, int clau) => Lliscant(
      key: ValueKey(clau),
      nom: nom,
      text: '${percent(v.de(clau))} %',
      valor: percent(v.de(clau)),
      estil: gran,
      estilText: gran.copyWith(fontSize: 20),
      onCanvi: (p) => posa({clau: dePercent(p)}),
    );
    void tria(ToSaturacio c) {
      final [r, g, b] = canalsDe(c);
      posa({e.posicio('R'): r, e.posicio('G'): g, e.posicio('B'): b});
    }

    final intensitat = e.clauIntensitat;
    return [
      if (e.teRgb) ...[
        Center(
          child: RodaColor(
            triat: toDe(
              v.valors[e.posicio('R')],
              v.valors[e.posicio('G')],
              v.valors[e.posicio('B')],
            ),
            onTria: tria,
          ),
        ),
        ColorsPreparats(onTria: tria),
      ],
      if (intensitat != null) lliscant(TextosV3.intensitat, intensitat),
      if (intensitat != null && v.de(intensitat) == 0)
        const Text(TextosV3.apagat, style: EstilsV3.petit),
      for (final (i, a) in e.atributs.indexed)
        if (a.esDeColor && !(e.teRgb && a.tipus != 'W'))
          lliscant(TextosV3.nomAtribut(a.tipus, a.canal), i),
    ];
  }
}

/// El que no cal gairebé mai: estroboscopi, canals no determinats i els números
/// que surten pel DMX.
class _MesOpcions extends StatelessWidget {
  const _MesOpcions(this.e, this.v, this.posa);

  final ElementEvo e;
  final ValorsElement v;
  final void Function(CanviValors) posa;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
    child: ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      title: const Text(TextosV3.mesOpcions, style: EstilsV3.etiqueta),
      children: [
        for (final (i, a) in e.atributs.indexed)
          if (a.tipus == 'E' || a.tipus == 'X')
            Lliscant(
              nom: TextosV3.nomAtribut(a.tipus, a.canal),
              text: '${percent(v.valors[i])} %',
              valor: percent(v.valors[i]),
              onCanvi: (p) => posa({i: dePercent(p)}),
            ),
        Text(
          TextosV3.surtDmx([
            for (final (i, f) in v.finals(e).indexed)
              '${TextosV3.nomAtribut(e.atributs[i].tipus, e.atributs[i].canal).toLowerCase()} $f',
          ]),
          style: EstilsV3.petit,
        ),
      ],
    ),
  );
}

/// Com es passa d'aquesta escena a la següent.
class _Transicio extends ConsumerWidget {
  const _Transicio(this.e, this.finals);

  final ElementEvo e;
  final List<int> finals;

  static const _corbes = [
    (Corba.lineal, TextosV3.lineal),
    (Corba.inSuau, TextosV3.inSuau),
    (Corba.outSuau, TextosV3.outSuau),
    (Corba.salt, TextosV3.salt),
  ];

  static Transicio _ambCorba(Transicio t, Corba corba) {
    if (corba == Corba.salt) {
      final mig = (t.inici + t.fi) ~/ 2;
      return Transicio(corba, mig, mig);
    }
    return t.corba == Corba.salt
        ? Transicio(corba, 0, 100)
        : Transicio(corba, t.inici, t.fi);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    final control = ref.read(sessioEvoProvider.notifier);
    final estat = sessio.estat;
    if (estat.nombreEscenes < 2) {
      return const Text(TextosV3.unaSolaEscena, style: EstilsV3.textFluix);
    }
    final s = sessio.escena;
    final seguent = s % estat.nombreEscenes + 1;
    final id = (element: e.id, escena: s);
    final t = sessio.transicio(id);
    final desti = sessio.valors((element: e.id, escena: seguent))?.finals(e);
    final durada = estat.escenes[s]?.transicio;
    if (t == null || desti == null || durada == null) {
      return const Text(TextosV3.llegintEscena, style: EstilsV3.textFluix);
    }
    void posa(Transicio nova) =>
        intenta(context, estat, () => control.posaTransicio(id, nova));
    String als(int p) => TextosV3.als(textDurada(durada * p / 100));
    final igual = finals.indexed.every((x) => x.$2 == desti[x.$1]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            Text(
              TextosV3.capA(
                estat.escenes[seguent]?.etiqueta ?? 'Escena $seguent',
              ),
              style: EstilsV3.subtitol.copyWith(fontSize: 18),
            ),
            Text(TextosV3.dura(textDurada(durada)), style: EstilsV3.petit),
          ],
        ),
        if (igual)
          const Text(TextosV3.noCanvia, style: EstilsV3.textFluix)
        else ...[
          FranjaTransicio(element: e, de: finals, a: desti, transicio: t),
          Opcions(
            opcions: [for (final (_, nom) in _corbes) nom],
            triada: _corbes.indexWhere((c) => c.$1 == t.corba),
            onTria: (i) => posa(_ambCorba(t, _corbes[i].$1)),
          ),
          Lliscant(
            key: const Key('inici'),
            nom: t.corba == Corba.salt ? TextosV3.deCop : TextosV3.comenca,
            text: als(t.inici),
            valor: t.inici,
            estil: EstilsV3.etiqueta,
            onCanvi: (p) => posa(
              Transicio(
                t.corba,
                p,
                t.corba == Corba.salt || p > t.fi ? p : t.fi,
              ),
            ),
          ),
          if (t.corba != Corba.salt)
            Lliscant(
              key: const Key('fi'),
              nom: TextosV3.acaba,
              text: als(t.fi),
              valor: t.fi,
              estil: EstilsV3.etiqueta,
              onCanvi: (p) =>
                  posa(Transicio(t.corba, p < t.inici ? p : t.inici, p)),
            ),
        ],
      ],
    );
  }
}
