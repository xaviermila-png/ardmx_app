import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../comu/colors.dart';
import '../comu/estils.dart';
import '../comu/mides.dart';
import '../comu/nom_bytes.dart';
import '../comu/peces.dart';
import '../comu/textos.dart';
import '../dades/cataleg.dart';
import '../dades/feines_xarxa.dart';
import '../dades/model.dart';
import '../dades/sessio.dart';
import '../dades/xarxa.dart';
import 'camp_adreca.dart';
import 'icones.dart';
import 'vista.dart';

/// Quin aparell s'afegeix.
class TriaAparell extends ConsumerWidget {
  const TriaAparell({super.key, required this.enrere});

  /// Com es diu el lloc on torna el botó.
  final String enrere;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vista = ref.read(vistaXarxaProvider.notifier);
    Widget opcio(ModelAparell m, String nom, String detall, [String? nota]) =>
        InkWell(
          onTap: () => vista.obre(VistaNou(m)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              spacing: 14,
              children: [
                Icon(iconaAparell(m), size: 40, color: ColorsV3.morat),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nom, style: EstilsV3.nom),
                      Text(detall, style: EstilsV3.petit),
                      if (nota != null)
                        Text(
                          nota,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: ColorsV3.be,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(MidesV3.marge, 8, MidesV3.marge, 24),
      children: [
        BotoEnrere(enrere, onPressed: vista.enrere),
        const SizedBox(height: 8),
        const Text(TextosV3.quinAparell, style: EstilsV3.titol),
        const SizedBox(height: 14),
        Targeta(
          marge: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              opcio(
                descodificador12,
                descodificador12.nom,
                '4 tires RGB o fins a 12 llums',
                'Provat amb l’ARDMX',
              ),
              const Divider(height: 1, color: ColorsV3.vora),
              opcio(
                focusRgbw4,
                focusRgbw4.nomCurt,
                'En mode de 4 o de 8 canals',
              ),
              const Divider(height: 1, color: ColorsV3.vora),
              opcio(focusRgb3, focusRgb3.nomCurt, '3 canals'),
            ],
          ),
        ),
      ],
    );
  }
}

/// Nom i adreça del dispositiu nou.
class NouDispositiu extends ConsumerStatefulWidget {
  const NouDispositiu(this.model, {super.key});

  final ModelAparell model;

  @override
  ConsumerState<NouDispositiu> createState() => _NouDispositiuState();
}

class _NouDispositiuState extends ConsumerState<NouDispositiu> {
  late ModelAparell _model = widget.model;
  late final TextEditingController _nom;
  int? _adreca;

  bool get _esRgbw => _model == focusRgbw4 || _model == focusRgbw8;

  @override
  void initState() {
    super.initState();
    final estat = ref.read(sessioEvoProvider).estat;
    final noms = {for (final d in estat.dispositius) d.nom};
    final proposta = Iterable.generate(
      maxDispositius + 1,
      (i) => '${_model.nomCurt} ${i + 1}',
    ).firstWhere((n) => !noms.contains(n));
    _nom = TextEditingController(text: proposta);
    _adreca = estat.primeraAdreca(_model.canals);
  }

  @override
  void dispose() {
    _nom.dispose();
    super.dispose();
  }

  Future<void> _afegeix(EstatEvo estat) async {
    final nom = tallaNom(_nom.text, maxBytesNomDispositiu).trim();
    final adreca = _adreca!;
    final vista = ref.read(vistaXarxaProvider.notifier);
    final numero = estat.primerNumeroLliure!;
    final fet = await intenta(
      context,
      estat,
      () => ref
          .read(feinesXarxaProvider)
          .afegeix(_model, nom.isEmpty ? _model.nomCurt : nom, adreca),
    );
    if (!mounted) return;
    // Encara que hagi fallat a mitges: s'ha de veure el que ha quedat a l'EVO.
    if (ref.read(sessioEvoProvider).estat.dispositiu(numero) != null) {
      vista.obre(VistaDispositiu(numero));
    }
    if (fet) avisa(context, '${TextosV3.posaAdreca}$adreca.');
  }

  @override
  Widget build(BuildContext context) {
    final estat = ref.watch(sessioEvoProvider).estat;
    final senseLloc =
        _adreca == null && estat.primeraAdreca(_model.canals) == null;
    final be = estudiaAdreca(estat, _adreca, _model.canals).be;
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              MidesV3.marge,
              8,
              MidesV3.marge,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BotoEnrere(
                  TextosV3.triaAltre,
                  onPressed: ref.read(vistaXarxaProvider.notifier).enrere,
                ),
                const SizedBox(height: 8),
                Text(
                  _esRgbw ? _model.nomCurt : _model.nom,
                  style: EstilsV3.titol,
                ),
                const SizedBox(height: 20),
                if (_esRgbw) ...[
                  const Text(TextosV3.quinMode, style: EstilsV3.etiqueta),
                  const SizedBox(height: 6),
                  DuesOpcions(
                    opcions: [
                      TextosV3.modeCanals(focusRgbw4.canals),
                      TextosV3.modeCanals(focusRgbw8.canals),
                    ],
                    triada: _model == focusRgbw4 ? 0 : 1,
                    onTria: (i) => setState(() {
                      // Si no s'ha tocat l'adreça proposada, se'n proposa una
                      // altra per a la mida nova.
                      final proposada =
                          _adreca == estat.primeraAdreca(_model.canals);
                      _model = i == 0 ? focusRgbw4 : focusRgbw8;
                      if (proposada) {
                        _adreca = estat.primeraAdreca(_model.canals);
                      }
                    }),
                  ),
                  const SizedBox(height: 20),
                ],
                const Text(TextosV3.comSeNDiu, style: EstilsV3.etiqueta),
                const SizedBox(height: 6),
                Semantics(
                  label: TextosV3.comSeNDiu,
                  child: TextField(
                    key: const Key('nom'),
                    controller: _nom,
                    style: EstilsV3.camp.copyWith(fontSize: 17),
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: const [LimitBytes(maxBytesNomDispositiu)],
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(TextosV3.perExemple, style: EstilsV3.petit),
                const SizedBox(height: 20),
                if (senseLloc)
                  Text(
                    TextosV3.capLloc(_model.canals),
                    style: EstilsV3.text.copyWith(color: ColorsV3.mal),
                  )
                else
                  CampAdreca(
                    estat: estat,
                    canals: _model.canals,
                    valor: _adreca,
                    ambDip: _model.ambDip,
                    onCanvi: (a) => setState(() => _adreca = a),
                  ),
                const SizedBox(height: 20),
                if (be)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ColorsV3.moratFons,
                      borderRadius: BorderRadius.circular(MidesV3.radiTargeta),
                    ),
                    child: Row(
                      spacing: 14,
                      children: [
                        Icon(
                          iconaAparell(_model),
                          size: 40,
                          color: ColorsV3.morat,
                        ),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              text: TextosV3.posaAdreca,
                              children: [
                                TextSpan(
                                  text: '$_adreca',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            style: EstilsV3.text.copyWith(
                              color: ColorsV3.moratFosc,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                const Spacer(),
                FilledButton(
                  onPressed: be ? () => _afegeix(estat) : null,
                  child: const Text(TextosV3.afegeixLo),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
