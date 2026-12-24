import 'package:flutter/material.dart';

/// The text button that closes a dialog without doing anything. The dialog returns [result]
/// (nothing by default).
///
/// The main button next to it is an `FsButton` with a width, or a `FilledButton`.
class FsDialogDismiss extends StatelessWidget {
  final String label;
  final Object? result;

  const FsDialogDismiss.cancel({super.key, this.result}) : label = 'Cancel';

  const FsDialogDismiss.close({super.key}) : label = 'Close', result = null;

  @override
  Widget build(BuildContext context) =>
      TextButton(onPressed: () => Navigator.pop(context, result), child: Text(label));
}
