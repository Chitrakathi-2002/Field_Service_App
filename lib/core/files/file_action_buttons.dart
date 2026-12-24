import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_spacing.dart';
import '../widgets/fs_button.dart';
import '../widgets/fs_feedback.dart';
import 'api_file.dart';
import 'file_delivery.dart';

/// "Save" and "Share" for a file the server makes on demand. In a browser: one "Download".
/// Meant for the actions of a dialog, which closes once the file is saved.
class FileActionButtons extends ConsumerStatefulWidget {
  final Future<ApiFile> Function() fetch;

  const FileActionButtons({super.key, required this.fetch});

  @override
  ConsumerState<FileActionButtons> createState() => _FileActionButtonsState();
}

enum _Action { save, share }

class _FileActionButtonsState extends ConsumerState<FileActionButtons> {
  _Action? _busy;

  Future<void> _run(_Action action) async {
    final delivery = ref.read(fileDeliveryProvider);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = action);
    try {
      final file = await widget.fetch();
      if (!mounted) return;
      if (action == _Action.share) {
        await delivery.share(file, origin: origin);
      } else if (await delivery.save(file) && mounted) {
        showFsSnackBar(context, '${file.name} saved', kind: FsSnackKind.success);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showFsError(context, e);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _button(_Action action, String text, IconData icon, FsButtonType type, double width) =>
      FsButton(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        text: text,
        icon: icon,
        type: type,
        isLoading: _busy == action,
        onPressed: _busy == null ? () => _run(action) : null,
      );

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(fileDeliveryProvider).canShare) {
      return _button(_Action.save, 'Download', Icons.download, FsButtonType.primary, 140);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button(_Action.save, 'Save', Icons.download, FsButtonType.secondary, 100),
        const SizedBox(width: AppSpacing.sm),
        _button(_Action.share, 'Share', Icons.share, FsButtonType.primary, 100),
      ],
    );
  }
}
