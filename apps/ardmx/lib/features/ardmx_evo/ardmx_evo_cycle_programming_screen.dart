import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/v_map.dart';
import '../../state/providers.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/circle_icon_button.dart';
import '../../widgets/editable_value_chip.dart';
import '../main_menu/widgets/volume_slider.dart';

/// Cycle Programming screen for the ARDMX EVO tree — near-duplicate of the
/// Mega's own [CycleProgrammingScreen] (same V10-V28/V50 protocol, ported
/// verbatim into the EVO firmware), kept as its own copy per the project's
/// separate-navigation-per-product decision.
class ArdmxEvoCycleProgrammingScreen extends ConsumerStatefulWidget {
  const ArdmxEvoCycleProgrammingScreen({super.key});

  @override
  ConsumerState<ArdmxEvoCycleProgrammingScreen> createState() =>
      _ArdmxEvoCycleProgrammingScreenState();
}

class _ArdmxEvoCycleProgrammingScreenState
    extends ConsumerState<ArdmxEvoCycleProgrammingScreen> {
  static const _pollInterval = Duration(milliseconds: 400);

  static List<String> _phaseNamesFor(int sceneCount) {
    final names = <String>[];
    for (var scene = 1; scene <= sceneCount; scene++) {
      names.add('Escena $scene');
      names.add('Transició a E${scene < sceneCount ? scene + 1 : 1}');
    }
    return names;
  }

  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _poll());
    _pollTimer = Timer.periodic(_pollInterval, (_) => _poll());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _poll() {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;

    ref.read(protocolProvider).requestAll([
      VIndex.playStop,
      VIndex.pause,
      VIndex.currentTime,
      VIndex.totalTime,
      VIndex.songNumber,
      VIndex.volume,
      VIndex.activeScenesCount,
      for (var i = 0; i < 8; i++) VIndex.periodDuration(i),
    ]);
  }

  Future<void> _editPeriod(int periodOffset, double current) async {
    final controller = TextEditingController(text: '${current.round()}');
    // Selected up front (not via a focus listener) so it's already
    // selected by the time autofocus below actually grants focus — typing
    // straight away overwrites the whole number instead of the user
    // having to clear it first, same as every other numeric field in the
    // app.
    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: controller.text.length,
    );
    String? error;

    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void submit() {
              final parsed = int.tryParse(controller.text);
              if (parsed == null || parsed < 0) {
                setDialogState(() => error = 'Ha de ser 0 o més');
                return;
              }
              Navigator.of(context).pop(parsed);
            }

            return AlertDialog(
              title: const Text('Temps acumulat (segons)'),
              content: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(errorText: error),
                onSubmitted: (_) => submit(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel·la'),
                ),
                TextButton(onPressed: submit, child: const Text("D'acord")),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      ref
          .read(appStateProvider.notifier)
          .setPeriodDuration(periodOffset, result.toDouble());
    }
  }

  /// Edits a phase's own length instead of its accumulated end time — the
  /// firmware only understands "acaba a" (V21-28 are accumulated seconds),
  /// but it already shifts every later point by the same delta whenever one
  /// is written (so their own durations stay put), so writing
  /// `previousAccumulated + durada` through the very same
  /// [setPeriodDuration] call [_editPeriod] uses gets the same result with
  /// no protocol change at all.
  Future<void> _editDuration(
    int periodOffset,
    double currentDuration,
    double previousAccumulated,
  ) async {
    final controller = TextEditingController(
      text: '${currentDuration.round()}',
    );
    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: controller.text.length,
    );
    String? error;

    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void submit() {
              final parsed = int.tryParse(controller.text);
              if (parsed == null || parsed <= 0) {
                setDialogState(() => error = 'Ha de ser més gran que 0');
                return;
              }
              Navigator.of(context).pop(parsed);
            }

            return AlertDialog(
              title: const Text('Durada (segons)'),
              content: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(errorText: error),
                onSubmitted: (_) => submit(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel·la'),
                ),
                TextButton(onPressed: submit, child: const Text("D'acord")),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      ref
          .read(appStateProvider.notifier)
          .setPeriodDuration(periodOffset, previousAccumulated + result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = ref.watch(appStateProvider.select((s) => s.isPlaying));
    final isPaused = ref.watch(appStateProvider.select((s) => s.isPaused));
    final currentTime =
        ref.watch(appStateProvider.select((s) => s.currentTime)) ?? 0;
    final totalTime =
        ref.watch(appStateProvider.select((s) => s.totalTime)) ?? 0;
    final songNumber = ref.watch(appStateProvider.select((s) => s.songNumber));
    final periods = [
      for (var i = 0; i < 8; i++)
        ref.watch(appStateProvider.select((s) => s.periodDuration(i))) ?? 0,
    ];
    final fraction = totalTime > 0
        ? (currentTime / totalTime).clamp(0.0, 1.0)
        : 0.0;

    final sceneCount =
        (ref.watch(appStateProvider.select((s) => s.activeScenesCount))) ?? 4;
    final periodCount = sceneCount.clamp(1, 4) * 2;
    final phaseNames = _phaseNamesFor(sceneCount.clamp(1, 4));

    int? activePeriod;
    if (isPlaying) {
      var previous = 0.0;
      for (var i = 0; i < periodCount; i++) {
        if (currentTime >= previous && currentTime < periods[i]) {
          activePeriod = i;
          break;
        }
        previous = periods[i];
      }
    }

    return AppScaffold(
      title: 'Programació Cicles',
      onBack: () => Navigator.of(context).pop(),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleIconButton(
                        icon: isPlaying && !isPaused
                            ? Icons.pause
                            : Icons.play_arrow,
                        onPressed: () {
                          final notifier = ref.read(appStateProvider.notifier);
                          if (!isPlaying) {
                            notifier.setPlaying(true);
                          } else {
                            notifier.setPaused(!isPaused);
                          }
                        },
                        tooltip: isPlaying && !isPaused ? 'Pausa' : 'Play',
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 6),
                      CircleIconButton(
                        icon: Icons.stop,
                        onPressed: () => ref
                            .read(appStateProvider.notifier)
                            .setPlaying(false),
                        tooltip: 'Stop',
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.errorContainer,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        !isPlaying
                            ? 'Aturat'
                            : (isPaused ? 'Pausa' : 'Reproduint'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text(
                        'Transcorregut',
                        style: TextStyle(fontSize: 11),
                      ),
                      const Spacer(),
                      const Text('Total', style: TextStyle(fontSize: 11)),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Container(
                              height: 32,
                              color: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                            ),
                            FractionallySizedBox(
                              widthFactor: fraction,
                              child: Container(
                                height: 32,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 70,
                        height: 32,
                        color: Theme.of(context).colorScheme.primary,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        // FittedBox instead of a fixed fontSize: a cycle
                        // running past 999s (totalTime 4+ digits) would
                        // otherwise clip inside this fixed-width box.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${currentTime.round()}" / ${totalTime.round()}"',
                            maxLines: 1,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Temps Transició Escenes',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Spacer(),
                        SizedBox(
                          width: 74,
                          child: Text(
                            'Acaba a',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        SizedBox(width: 8),
                        SizedBox(
                          width: 74,
                          child: Text(
                            'Durada',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < periodCount; i++) ...[
                        _PeriodRow(
                          label: phaseNames[i],
                          active: activePeriod != null && i <= activePeriod,
                          accumulated: periods[i],
                          duration: (periods[i] - (i == 0 ? 0 : periods[i - 1]))
                              .clamp(0, double.infinity),
                          onTapAccumulated: () => _editPeriod(i, periods[i]),
                          onTapDuration: () => _editDuration(
                            i,
                            (periods[i] - (i == 0 ? 0 : periods[i - 1])).clamp(
                              0,
                              double.infinity,
                            ),
                            i == 0 ? 0 : periods[i - 1],
                          ),
                        ),
                        const SizedBox(height: 1),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: VolumeSlider(
              titleFontSize: 14,
              titleAlignment: Alignment.bottomRight,
              leadingAlignment: Alignment.bottomLeft,
              titleRowHeight: 20,
              thumbSize: 30,
              leading: Text(
                songNumber == null || songNumber == 0
                    ? 'Cançó: Off'
                    : 'Cançó: $songNumber',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodRow extends StatelessWidget {
  const _PeriodRow({
    required this.label,
    required this.active,
    required this.accumulated,
    required this.duration,
    required this.onTapAccumulated,
    required this.onTapDuration,
  });

  final String label;
  final bool active;
  final double accumulated;
  final double duration;
  final VoidCallback onTapAccumulated;
  final VoidCallback onTapDuration;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      // Only a top border (not top+bottom): consecutive active rows used to
      // each draw their own bottom+top border, showing as two close-together
      // lines between phases — a single top border per row shows one line
      // at each boundary instead, and saves a bit of vertical space.
      decoration: active
          ? BoxDecoration(
              color: scheme.primaryContainer,
              border: Border(
                top: BorderSide(color: scheme.primary, width: 1.5),
              ),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // Green rather than primary — an "on/lit" indicator, not a brand
              // selection state.
              color: active
                  ? Colors.green.shade600
                  : scheme.surfaceContainerHighest,
              border: Border.all(
                color: scheme.onSurface.withValues(alpha: 0.3),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // "Acaba a" (temps acumulat) i "Durada" són dues vistes del
          // mateix valor V21-28 — editar-ne qualsevol escriu l'acumulat
          // real (vegeu _editDuration), així que totes dues es mostren amb
          // el mateix aspecte "editable".
          EditableValueChip(
            value: '${accumulated.round()}"',
            width: 74,
            height: 36,
            valueFontSize: 14,
            iconSize: 14,
            dense: true,
            onTap: onTapAccumulated,
          ),
          const SizedBox(width: 8),
          EditableValueChip(
            value: '${duration.round()}"',
            width: 74,
            height: 36,
            valueFontSize: 14,
            iconSize: 14,
            dense: true,
            backgroundColor: scheme.secondary,
            foregroundColor: scheme.onSecondary,
            onTap: onTapDuration,
          ),
        ],
      ),
    );
  }
}
