import 'package:flutter/material.dart';

import '../layout/breakpoints.dart';
import '../theme/app_colors.dart';
import 'fs_state_views.dart';

enum FsSnackKind { info, success, error }

/// Shows a short message at the bottom of the screen. Errors use the danger colour; anything
/// that is not an [ApiException] is shown as a neutral sentence via [describeError].
void showFsSnackBar(BuildContext context, String message, {FsSnackKind kind = FsSnackKind.info}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        // A full-width bar would run across the sidebar on tablets and desktop.
        width: ScreenSize.of(context).isCompact ? null : 480,
        backgroundColor: switch (kind) {
          FsSnackKind.info => null,
          FsSnackKind.success => AppColors.successDark,
          FsSnackKind.error => AppColors.error,
        },
      ),
    );
}

/// Shows [error] to the user. From inside a dialog or sheet it opens an alert on top: a snack
/// bar would sit behind the dialog, dimmed and easy to miss.
void showFsError(BuildContext context, Object error) {
  final message = describeError(error);
  if (ModalRoute.of(context) is! PopupRoute) {
    showFsSnackBar(context, message, kind: FsSnackKind.error);
    return;
  }
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.error_outline, color: AppColors.error),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Text(message, textAlign: TextAlign.center),
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
    ),
  );
}

/// Asks the user to confirm an action. Returns true only on an explicit confirm.
Future<bool> confirmFsAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Text(message),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: destructive ? FilledButton.styleFrom(backgroundColor: AppColors.error) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
