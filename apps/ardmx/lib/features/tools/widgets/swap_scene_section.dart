import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/protocol/virtuino_update.dart';
import '../../../state/providers.dart';
import '../../system_config/config_json.dart';

/// Swaps every managed channel's values between two chosen scenes — same
/// round-trip shape as `CopySceneSection`, but exchanging the two values
/// instead of overwriting one with the other.
/// Transitions are untouched, same as copying: they stay tied to their
/// position in the cycle (transition N is always "between scene N and
/// N+1"), not to which values sit in those scene slots — see
/// [CopySceneSection]'s own doc for why reordering any further than this
/// (e.g. letting transitions "follow" a scene) would be a much bigger,
/// firmware-side change.
class SwapSceneSection extends ConsumerStatefulWidget {
  const SwapSceneSection({super.key, required this.channelCountVIndex});

  final int channelCountVIndex;

  @override
  ConsumerState<SwapSceneSection> createState() => _SwapSceneSectionState();
}

class _SwapSceneSectionState extends ConsumerState<SwapSceneSection> {
  static const _channelBulkVIndex = 71;
  static const _roundTripTimeout = Duration(milliseconds: 800);

  bool _running = false;
  String? _statusText;
  int _progress = 0;
  int _progressTotal = 1;
  int _escenaA = 1;
  int _escenaB = 2;

  Future<double?> _readValue(int index) async {
    final protocol = ref.read(protocolProvider);
    final completer = Completer<double?>();
    late final StreamSubscription<VirtuinoUpdate> sub;
    sub = protocol.updates.listen((update) {
      if (update is VirtuinoVUpdate &&
          update.index == index &&
          !completer.isCompleted) {
        completer.complete(update.value);
      }
    });
    protocol.requestV(index);
    final result = await completer.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () => null,
    );
    await sub.cancel();
    return result;
  }

  Future<String?> _channelRoundTripOnce(String payload) async {
    final protocol = ref.read(protocolProvider);
    final completer = Completer<String?>();
    late final StreamSubscription<VirtuinoUpdate> sub;
    sub = protocol.updates.listen((update) {
      if (update is VirtuinoTUpdate &&
          update.index == _channelBulkVIndex &&
          !completer.isCompleted) {
        completer.complete(update.text);
      }
    });
    protocol.writeText(_channelBulkVIndex, payload);
    final reply = await completer.future.timeout(
      _roundTripTimeout,
      onTimeout: () => null,
    );
    await sub.cancel();
    return reply;
  }

  Future<String?> _channelRoundTrip(String payload) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final reply = await _channelRoundTripOnce(payload);
      if (reply != null) return reply;
    }
    return null;
  }

  (List<int>, List<TransicioConfigEntry>, String)? _parseChannelReply(
    String? reply,
  ) {
    if (reply == null) return null;
    final parts = reply.split('|');
    if (parts.length < 13) return null;
    final valors = [for (var i = 0; i < 4; i++) int.tryParse(parts[i]) ?? 0];
    final transicions = [
      for (var i = 0; i < 4; i++)
        TransicioConfigEntry(
          tipus: int.tryParse(parts[4 + i * 2]) ?? 0,
          saltPercent: int.tryParse(parts[4 + i * 2 + 1]) ?? 0,
        ),
    ];
    final name = parts.sublist(12).join('|');
    return (valors, transicions, name);
  }

  Future<bool> _assignChannelVerified(ChannelConfigEntry entry) async {
    final transicionsPart = [
      for (final t in entry.transicions) '${t.tipus}|${t.saltPercent}',
    ].join('|');
    final payload =
        '${entry.number}|${entry.valors.join('|')}|$transicionsPart|${entry.name}';

    for (var attempt = 0; attempt < 6; attempt++) {
      final parsed = _parseChannelReply(await _channelRoundTripOnce(payload));
      if (parsed != null &&
          _listEquals(parsed.$1, entry.valors) &&
          _transitionsEqual(parsed.$2, entry.transicions) &&
          parsed.$3 == entry.name) {
        return true;
      }
      await Future.delayed(const Duration(milliseconds: 400));
    }
    return false;
  }

  bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool _transitionsEqual(
    List<TransicioConfigEntry> a,
    List<TransicioConfigEntry> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].tipus != b[i].tipus || a[i].saltPercent != b[i].saltPercent) {
        return false;
      }
    }
    return true;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _swap(int a, int b) async {
    if (a == b) {
      _showMessage('Tria dues escenes diferents.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bescanviar valors?'),
        content: Text(
          "Es bescanviaran tots els valors entre l'escena $a i l'escena $b, "
          'a tots els canals gestionats. Els noms i les transicions de cada '
          'canal no es toquen (es queden a la mateixa posició del cicle). '
          'Aquesta acció no es pot desfer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel·lar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Bescanviar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _running = true;
      _statusText = 'Llegint nombre de canals…';
      _progress = 0;
      _progressTotal = 1;
    });
    try {
      final numeroCanals = await _readValue(widget.channelCountVIndex);
      if (numeroCanals == null || numeroCanals <= 0) {
        _showMessage('No s\'ha pogut llegir el nombre de canals gestionables.');
        return;
      }
      final canalsCount = numeroCanals.round();
      setState(() {
        _progressTotal = canalsCount;
        _statusText = 'Bescanviant escena $a <-> escena $b…';
      });

      final failed = <int>[];
      for (var channel = 1; channel <= canalsCount; channel++) {
        final parsed = _parseChannelReply(await _channelRoundTrip('$channel'));
        if (parsed == null) {
          failed.add(channel);
        } else {
          final (valors, transicions, name) = parsed;
          final newValors = [...valors];
          newValors[a - 1] = valors[b - 1];
          newValors[b - 1] = valors[a - 1];
          final ok = await _assignChannelVerified(
            ChannelConfigEntry(
              number: channel,
              valors: newValors,
              name: name,
              transicions: transicions,
            ),
          );
          if (!ok) failed.add(channel);
        }
        if (!mounted) return;
        setState(() => _progress = channel);
      }

      _showMessage(
        failed.isEmpty
            ? 'Escenes bescanviades.'
            : 'Bescanviat amb incidències — ${failed.length} canal(s) no '
                  'confirmats: ${failed.join(', ')}.',
      );
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final numeroEscenes =
        ref.watch(appStateProvider.select((s) => s.activeScenesCount)) ?? 1;

    if (_running) {
      return Column(
        children: [
          Text(_statusText ?? '', style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: _progressTotal > 0 ? _progress / _progressTotal : null,
          ),
          const SizedBox(height: 4),
          Text(
            _progressTotal > 0 ? 'Canal $_progress de $_progressTotal' : '',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      );
    }

    if (numeroEscenes <= 1) {
      return const Text(
        'Calen almenys 2 escenes actives per poder bescanviar-ne els canals.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13),
      );
    }

    final escenaA = _escenaA.clamp(1, numeroEscenes);
    final escenaB = _escenaB.clamp(1, numeroEscenes);

    // Mateix disseny (dropdown, no SegmentedButton) que CopySceneSection,
    // pel mateix motiu: amb 4 escenes actives no càpiga l'ample d'un mòbil.
    Widget picker(int value, ValueChanged<int> onChanged) {
      return Expanded(
        child: DropdownButton<int>(
          value: value,
          isExpanded: true,
          items: [
            for (var s = 1; s <= numeroEscenes; s++)
              DropdownMenuItem(value: s, child: Text('Escena $s')),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      );
    }

    return Column(
      children: [
        const Text(
          "Bescanvia tots els valors dels canals gestionats entre dues "
          'escenes — útil per reordenar el cicle sense perdre cap valor. '
          'Només es bescanvien els nivells: les transicions no es toquen, '
          'es queden a la mateixa posició del cicle.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            picker(escenaA, (v) => setState(() => _escenaA = v)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Icon(Icons.swap_horiz),
            ),
            picker(escenaB, (v) => setState(() => _escenaB = v)),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _swap(escenaA, escenaB),
          icon: const Icon(Icons.swap_horiz),
          label: const Text('Bescanviar'),
        ),
      ],
    );
  }
}
