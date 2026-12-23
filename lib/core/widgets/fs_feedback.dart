import 'package:flutter/material.dart';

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
        backgroundColor: switch (kind) {
          FsSnackKind.info => null,
          FsSnackKind.success => AppColors.successDark,
          FsSnackKind.error => AppColors.error,
        },
      ),
    );
}

void showFsError(BuildContext context, Object error) =>
    showFsSnackBar(context, describeError(error), kind: FsSnackKind.error);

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
      content: Text(message),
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
