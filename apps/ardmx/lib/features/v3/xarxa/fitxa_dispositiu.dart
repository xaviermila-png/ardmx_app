import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../dades/cataleg.dart';
import '../dades/feines_xarxa.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import '../dades/xarxa.dart';
import '../escenes/llum.dart';
import '../escenes/peces_escenes.dart';
import 'camp_adreca.dart';
import 'vista.dart';

/// Quin element fa pampallugues ara mateix.
final provantProvider = NotifierProvider.autoDispose<ControlProva, IdElement?>(
  ControlProva.new,
);

class ControlProva extends Notifier<IdElement?> {
  Timer? _rellotge;

  @override
  IdElement? build() {
    ref.onDispose(() => _rellotge?.cancel());
    return null;
  }

  Future<void> prova(IdElement id) async {
    final durada = await ref.read(sessioEvoProvider.notifier).prova(id);
    if (!ref.mounted) return;
    // L'EVO només en prova un cada vegada: la nova acaba la d'abans.
    _rellotge?.cancel();
    state = id;
    _rellotge = Timer(durada, () => state = null);
  }
}

/// Un dispositiu: adreça, nom i què hi ha connectat.
class FitxaDispositiu extends ConsumerWidget {
  const FitxaDispositiu(this.d, {super.key, this.enrere});

  final DispositiuEvo d;

  /// Com es diu el lloc on torna el botó. null: no n'hi ha (tauleta).
  final String? enrere;

  Future<void> _canviaNom(BuildContext context, WidgetRef ref) async {
    final estat = ref.read(sessioEvoProvider).estat;
    final feines = ref.read(feinesXarxaProvider);
    final noms = await demanaNoms(
      context,
      titol: TextosV3.canviaNom,
      explicacio: TextosV3.perExemple,
      accio: TextosV3.canvia,
      noms: [(etiqueta: TextosV3.comSeNDiu, proposta: d.nomVisible)],
      maxBytes: maxBytesNomDispositiu,
    );
    if (noms == null || noms.single == d.nom || !context.mounted) return;
    await intenta(context, estat, () => feines.canviaNom(d, noms.single));
  }

  Future<void> _canviaAdreca(BuildContext context, WidgetRef ref) async {
    final estat = ref.read(sessioEvoProvider).estat;
    final feines = ref.read(feinesXarxaProvider);
    final adreca = await showDialog<int>(
      context: context,
      builder: (_) => _DialegAdreca(estat, d),
    );
    if (adreca == null || !context.mounted) return;
    final fet = await intenta(
      context,
      estat,
      () => feines.canviaAdreca(d, adreca),
    );
    if (fet && context.mounted) {
      avisa(context, TextosV3.adrecaCanviada(adreca));
    }
  }

  Future<void> _treu(BuildContext context, WidgetRef ref) async {
    final estat = ref.read(sessioEvoProvider).estat;
    final feines = ref.read(feinesXarxaProvider);
    final vista = ref.read(vistaXarxaProvider.notifier);
    final segur = await confirma(
      context,
      titol: TextosV3.treure(d.nomVisible),
      detall: TextosV3.treureDetall(d.adreca, d.ultimCanal),
      accio: TextosV3.treuLo,
    );
    if (!segur || !context.mounted) return;
    final avisos = ScaffoldMessenger.of(context);
    if (await intenta(context, estat, () => feines.treu(d))) {
      vista.obre(const VistaLlista());
      avisos
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(TextosV3.tret(d.nomVisible)),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessio = ref.watch(sessioEvoProvider);
    final aparell = d.aparell;
    final ambProva = aparell?.admetProva ?? false;
    final menu = PopupMenuButton<void>(
      tooltip: TextosV3.mesOpcions,
      icon: const Icon(Icons.more_vert),
      itemBuilder: (_) => [
        PopupMenuItem(
          onTap: () => _canviaNom(context, ref),
          child: const Text(TextosV3.canviaNom),
        ),
        PopupMenuItem(
          onTap: () => _treu(context, ref),
          child: const Text(TextosV3.treu),
        ),
      ],
    );
    final titol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InkWell(
                onTap: () => _canviaNom(context, ref),
                child: Text(d.nomVisible, style: EstilsV3.titol),
              ),
            ),
            IconButton(
              onPressed: () => _canviaNom(context, ref),
              tooltip: TextosV3.canviaNom,
              color: ColorsV3.morat,
              icon: const Icon(Icons.edit_outlined, size: 22),
            ),
          ],
        ),
        Text(d.tipus, style: EstilsV3.textFluix),
      ],
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(MidesV3.marge, 8, MidesV3.marge, 28),
      children: [
        if (enrere != null) ...[
          Row(
            children: [
              Expanded(
                child: BotoEnrere(
                  enrere!,
                  onPressed: ref.read(vistaXarxaProvider.notifier).enrere,
                ),
              ),
              menu,
            ],
          ),
          const SizedBox(height: 8),
        ],
        LayoutBuilder(
          builder: (context, mida) {
            final junts = mida.maxWidth >= MidesV3.ampladaTitolIAdreca;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: titol),
                    if (junts) ...[
                      const SizedBox(width: 14),
                      Expanded(child: _adreca(context, ref)),
                    ],
                    if (enrere == null) menu,
                  ],
                ),
                if (!junts) _adreca(context, ref),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        const Text(TextosV3.queHiHa, style: EstilsV3.subtitol),
        const SizedBox(height: 4),
        Text(
          ambProva ? TextosV3.posaNomsIProva : TextosV3.posaNoms,
          style: EstilsV3.textFluix,
        ),
        if (_senseColor(sessio.estat)) ...[
          const SizedBox(height: 8),
          const Text(TextosV3.triaColor, style: EstilsV3.text),
        ],
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, mida) {
            const separacio = 14.0;
            final columnes = mida.maxWidth >= 600 ? 2 : 1;
            final amplada =
                (mida.maxWidth - separacio * (columnes - 1)) / columnes;
            return Wrap(
              spacing: separacio,
              runSpacing: separacio,
              children: [
                for (final bloc in _blocs(ambProva))
                  SizedBox(width: amplada, child: bloc),
              ],
            );
          },
        ),
      ],
    );
  }

  /// Un focus amb canal d'intensitat acabat d'afegir: té la intensitat a dalt
  /// però cap color a cap escena.
  bool _senseColor(EstatEvo estat) => d.elements.any(
    (e) =>
        e.te('I') &&
        e.te('R') &&
        estat.escenaLlegida(1) &&
        Iterable.generate(estat.nombreEscenes, (i) => i + 1).every((s) {
          final v = estat.valors[(element: e.id, escena: s)];
          return v != null &&
              e.atributs.indexed.every(
                (x) => !x.$2.esDeColor || v.valors[x.$1] == 0,
              );
        }),
  );

  List<Widget> _blocs(bool ambProva) {
    if (d.aparell?.perSortides ?? false) {
      return [
        for (final s in Sortida.de(d))
          _TargetaSortida(d, s, ambProva, key: ValueKey(s.numero)),
      ];
    }
    if (d.elements.isEmpty) {
      return const [Text(TextosV3.senseElements, style: EstilsV3.textFluix)];
    }
    return [
      for (final e in d.elements)
        Targeta(
          key: ValueKey(e.id),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              _Capcalera(
                d.aparell == null ? TextosV3.nomLlum : TextosV3.llumDelFocus,
                TextosV3.canals(e.atributs.first.canal, e.atributs.last.canal),
              ),
              _FilaElement(e, ambProva),
            ],
          ),
        ),
    ];
  }

  Widget _adreca(BuildContext context, WidgetRef ref) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
    decoration: BoxDecoration(
      color: ColorsV3.moratFons,
      borderRadius: BorderRadius.circular(MidesV3.radiTargeta),
    ),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(TextosV3.adreca, style: EstilsV3.petit),
              Text(
                '${d.adreca}',
                style: const TextStyle(
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: ColorsV3.moratFosc,
                ),
              ),
              Text(
                TextosV3.ocupa(d.adreca, d.ultimCanal),
                style: EstilsV3.petit,
              ),
            ],
          ),
        ),
        OutlinedButton(
          style: EstilsV3.botoTargeta,
          onPressed: () => _canviaAdreca(context, ref),
          child: const Text(TextosV3.canvia),
        ),
      ],
    ),
  );
}

class _DialegAdreca extends StatefulWidget {
  const _DialegAdreca(this.estat, this.d);

  final EstatEvo estat;
  final DispositiuEvo d;

  @override
  State<_DialegAdreca> createState() => _DialegAdrecaState();
}

class _DialegAdrecaState extends State<_DialegAdreca> {
  late int? _adreca = widget.d.adreca;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final be =
        _adreca != d.adreca &&
        estudiaAdreca(widget.estat, _adreca, d.canals, excepte: d.numero).be;
    return AlertDialog(
      title: const Text(TextosV3.canviaAdreca),
      scrollable: true,
      constraints: MidesV3.dialeg,
      content: CampAdreca(
        estat: widget.estat,
        canals: d.canals,
        excepte: d.numero,
        valor: _adreca,
        ambDip: d.aparell?.ambDip ?? false,
        onCanvi: (a) => setState(() => _adreca = a),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(TextosV3.cancella),
        ),
        FilledButton(
          onPressed: be ? () => Navigator.pop(context, _adreca) : null,
          child: const Text(TextosV3.canvia),
        ),
      ],
    );
  }
}

class _Capcalera extends StatelessWidget {
  const _Capcalera(this.titol, this.canals);

  final String titol, canals;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      Text(titol, style: EstilsV3.nom.copyWith(fontSize: 16)),
      Text(canals, style: EstilsV3.petit),
    ],
  );
}

class _TargetaSortida extends ConsumerWidget {
  const _TargetaSortida(this.d, this.s, this.ambProva, {super.key});

  final DispositiuEvo d;
  final Sortida s;
  final bool ambProva;

  Future<void> _tria(BuildContext context, WidgetRef ref, int opcio) async {
    final estat = ref.read(sessioEvoProvider).estat;
    final feines = ref.read(feinesXarxaProvider);
    final separa = opcio == 1;
    final perduts = separa ? s.nomsSiSepara : s.nomsSiAjunta;
    final noms = await demanaNoms(
      context,
      titol: separa ? TextosV3.separaTitol : TextosV3.ajuntaTitol,
      avis: perduts.isEmpty ? null : TextosV3.esPerdran(perduts),
      explicacio: separa ? TextosV3.nomsNous : TextosV3.nomNou,
      accio: separa ? TextosV3.separa : TextosV3.ajunta,
      maxBytes: maxBytesNomElement,
      noms: separa
          ? [
              for (final c in s.perSeparar)
                (etiqueta: TextosV3.nomCanal(c), proposta: 'Llum $c'),
            ]
          : [(etiqueta: TextosV3.nomTira, proposta: 'Tira ${s.numero}')],
    );
    if (noms == null || !context.mounted) return;
    await intenta(
      context,
      estat,
      () => separa
          ? feines.separa(d, s, Map.fromIterables(s.perSeparar, noms))
          : feines.ajunta(d, s, noms.single),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forma = s.forma;
    return Targeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _Capcalera(
            TextosV3.sortida(s.numero),
            TextosV3.canals(s.canals.first, s.canals.last),
          ),
          if (forma == FormaSortida.altra)
            const Text(TextosV3.altraForma, style: EstilsV3.petit)
          else
            Opcions(
              opcions: const [TextosV3.tiraRgb, TextosV3.tresLlums],
              triada: switch (forma) {
                FormaSortida.tira => 0,
                FormaSortida.llums => 1,
                _ => null,
              },
              onTria: (i) => _tria(context, ref, i),
            ),
          if (forma == FormaSortida.aMitges)
            Text(
              TextosV3.aMitges,
              style: EstilsV3.petit.copyWith(color: ColorsV3.mal),
            ),
          for (final e in s.elements)
            _FilaElement(e, ambProva, key: ValueKey(e.id)),
        ],
      ),
    );
  }
}

/// Nom d'un llum i el botó per reconèixer-lo.
class _FilaElement extends ConsumerWidget {
  const _FilaElement(this.e, this.ambProva, {super.key});

  final ElementEvo e;
  final bool ambProva;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = e.te('R') || e.te('G') || e.te('B');
    final teLlum = e.atributs.any((a) => a.tipus == 'I' || a.esDeColor);
    final provant = ref.watch(provantProvider) == e.id;
    final feines = ref.watch(feinesXarxaProvider);
    final sessio = ref.watch(sessioEvoProvider);
    final estat = sessio.estat;
    final valors = sessio.valors((element: e.id, escena: sessio.escena));
    return Row(
      spacing: 8,
      children: [
        CercleLlum(
          color: valors == null ? null : colorQueSurt(e, valors.finals(e)),
          nom: e.nomVisible,
          onTap: () =>
              ref.read(vistaXarxaProvider.notifier).obre(VistaElement(e.id)),
        ),
        Expanded(
          child: CampNom(
            valor: e.nom,
            maxBytes: maxBytesNomElement,
            etiqueta: color
                ? TextosV3.nomTira
                : TextosV3.nomCanal(e.atributs.first.canal),
            desa: (nom) => intenta(
              context,
              estat,
              () => feines.canviaNomElement(e.id, nom),
            ),
          ),
        ),
        if (ambProva && teLlum)
          OutlinedButton(
            // Amplada fixa: el botó no s'ha de moure quan canvia el text.
            style: EstilsV3.botoTargeta
                .merge(
                  OutlinedButton.styleFrom(
                    backgroundColor: provant ? ColorsV3.morat : null,
                    foregroundColor: provant ? Colors.white : null,
                  ),
                )
                .copyWith(
                  minimumSize: const WidgetStatePropertyAll(
                    Size(80, MidesV3.botoTargeta),
                  ),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
            onPressed: () => intenta(
              context,
              estat,
              () => ref.read(provantProvider.notifier).prova(e.id),
            ),
            child: Text(provant ? TextosV3.provant : TextosV3.prova),
          ),
      ],
    );
  }
}
