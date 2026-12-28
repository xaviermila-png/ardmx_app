import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shows a blocking PIN dialog and checks it with [verify] (V73) — returns
/// whether it was accepted. Shared by Splash and the v3 reconnect flow. The
/// caller must disconnect when this returns false.
Future<bool> promptForPin(
  BuildContext context,
  Future<bool> Function(String pin) verify,
) async {
  final controller = TextEditingController();
  var verified = false;
  var checking = false;
  String? error;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        Future<void> submit() async {
          setDialogState(() {
            checking = true;
            error = null;
          });
          final ok = await verify(controller.text);
          if (ok) {
            verified = true;
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          } else if (dialogContext.mounted) {
            controller.clear();
            setDialogState(() {
              checking = false;
              error = 'PIN incorrecte.';
            });
          }
        }

        return AlertDialog(
          title: const Text('PIN de connexió'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            maxLength: 4,
            autofocus: true,
            obscureText: true,
            enabled: !checking,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              counterText: '',
              errorText: error,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(
              onPressed: checking
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel·la'),
            ),
            FilledButton(
              onPressed: checking ? null : submit,
              child: checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Entrar'),
            ),
          ],
        );
      },
    ),
  );
  return verified;
}
