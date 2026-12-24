import 'package:flutter/material.dart';

import '../layout/breakpoints.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'fs_card.dart';

/// Errors appear on submit, then clear as soon as the person corrects the field.
const fsAutovalidate = AutovalidateMode.onUserInteractionIfError;

/// Responsive shell for full-page forms: centered up to [ContentWidth.form] on tablets/desktop
/// and edge-to-edge on compact phones.
class FsFormShell extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final Widget child;
  final double maxWidth;

  const FsFormShell({
    super.key,
    required this.formKey,
    required this.child,
    this.maxWidth = ContentWidth.form,
  });

  @override
  Widget build(BuildContext context) {
    final screen = ScreenSize.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.all(screen.pagePadding),
      child: MaxWidth(
        maxWidth: maxWidth,
        child: FsCard(
          padding: EdgeInsets.all(screen.isCompact ? AppSpacing.lg : AppSpacing.xxl),
          child: Form(key: formKey, autovalidateMode: fsAutovalidate, child: child),
        ),
      ),
    );
  }
}

/// Places [left] and [right] side-by-side on tablets/desktop and stacks them on phones.
class FsFormRow extends StatelessWidget {
  final Widget left;
  final Widget right;
  final double gap;

  const FsFormRow({
    super.key,
    required this.left,
    required this.right,
    this.gap = AppSpacing.mdPlus,
  });

  @override
  Widget build(BuildContext context) {
    if (ScreenSize.of(context).isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          left,
          SizedBox(height: gap),
          right,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        SizedBox(width: gap),
        Expanded(child: right),
      ],
    );
  }
}

/// Form submit action area: full-width on phones, right-aligned compact button on tablet/desktop.
class FsFormActions extends StatelessWidget {
  final Widget primary;
  final double desktopWidth;

  const FsFormActions({super.key, required this.primary, this.desktopWidth = 220});

  @override
  Widget build(BuildContext context) {
    if (ScreenSize.of(context).isCompact) {
      return SizedBox(width: double.infinity, child: primary);
    }
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(width: desktopWidth, child: primary),
    );
  }
}

/// Consistent width & scroll wrapper for modal dialog forms across mobile and desktop.
class FsDialogForm extends StatelessWidget {
  final GlobalKey<FormState>? formKey;
  final Widget child;
  final double maxWidth;

  const FsDialogForm({super.key, this.formKey, required this.child, this.maxWidth = 440});

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      width: maxWidth,
      child: SingleChildScrollView(child: child),
    );
    if (formKey == null) return content;
    return Form(key: formKey, autovalidateMode: fsAutovalidate, child: content);
  }
}

/// Popup dialog shell for multi-field forms on tablet/desktop so they overlay the current page
/// instead of leaving a blank full-screen background.
class FsFormDialog extends StatelessWidget {
  final String title;
  final GlobalKey<FormState> formKey;
  final Widget child;
  final double maxWidth;

  const FsFormDialog({
    super.key,
    required this.title,
    required this.formKey,
    required this.child,
    this.maxWidth = ContentWidth.form,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.xxl),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.mdPlus,
              ),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: AppTextStyles.titleMedium)),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Form(key: formKey, autovalidateMode: fsAutovalidate, child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
