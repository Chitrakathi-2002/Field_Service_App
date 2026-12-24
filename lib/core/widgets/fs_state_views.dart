import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/api_exception.dart';
import '../layout/breakpoints.dart';
import '../theme/app_colors.dart';
import '../theme/app_icon_size.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'fs_card.dart';

/// A readable message for any error a screen may receive. API errors carry a message written
/// for users; anything else (timeouts, parsing) gets a neutral sentence, never a stack trace.
String describeError(Object? error, {String fallback = 'Something went wrong. Please try again.'}) {
  if (error is ApiException && error.message.trim().isNotEmpty) return error.message;
  return fallback;
}

/// Renders an [AsyncValue] with the app's standard loading, error and empty states.
///
/// Every state is scrollable, so a surrounding `RefreshIndicator` works even when the list is
/// empty or failed to load.
class FsAsyncView<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;

  /// When it returns true, [empty] is shown instead of [data].
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final Widget? loading;

  /// Used in the error title: "Couldn't load customers".
  final String what;

  const FsAsyncView({
    super.key,
    required this.value,
    required this.data,
    required this.what,
    this.onRetry,
    this.isEmpty,
    this.empty,
    this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      loading: () => loading ?? const FsSkeletonList(),
      error: (err, _) => FsScrollableFill(
        child: FsErrorState(
          title: "Couldn't load $what",
          message: describeError(err),
          onRetry: onRetry,
        ),
      ),
      data: (d) {
        if (isEmpty != null && isEmpty!(d) && empty != null) {
          return FsScrollableFill(child: empty!);
        }
        return data(d);
      },
    );
  }
}

/// Centres [child] in the available space while staying scrollable (for pull-to-refresh).
class FsScrollableFill extends StatelessWidget {
  final Widget child;

  const FsScrollableFill({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight.isFinite ? constraints.maxHeight : 0,
            minWidth: constraints.maxWidth,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class FsEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const FsEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return _StateLayout(
      icon: icon,
      iconColor: AppColors.accentDark,
      iconBackground: AppColors.accentLight,
      title: title,
      message: message,
      action: actionLabel != null && onAction != null
          ? OutlinedButton.icon(
              onPressed: onAction,
              icon: Icon(actionIcon ?? Icons.add, size: AppIconSize.sm),
              label: Text(actionLabel!),
            )
          : null,
    );
  }
}

class FsErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const FsErrorState({super.key, required this.title, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return _StateLayout(
      icon: Icons.cloud_off_outlined,
      iconColor: AppColors.error,
      iconBackground: AppColors.errorLight,
      title: title,
      message: message,
      action: onRetry == null
          ? null
          : OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: AppIconSize.sm),
              label: const Text('Try again'),
            ),
    );
  }
}

class _StateLayout extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String? message;
  final Widget? action;

  const _StateLayout({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: iconBackground, shape: BoxShape.circle),
              child: Icon(icon, size: 30, color: iconColor),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(title, style: AppTextStyles.titleMedium, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(message!, style: AppTextStyles.bodySecondary, textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: AppSpacing.xl), action!],
          ],
        ),
      ),
    );
  }
}

/// Placeholder rows shaped like list cards. Static on purpose: no shimmer animation, so it
/// costs nothing to draw and never keeps the GPU busy.
class FsSkeletonList extends StatelessWidget {
  final int count;

  const FsSkeletonList({super.key, this.count = 6});

  @override
  Widget build(BuildContext context) {
    final pad = ScreenSize.of(context).pagePadding;
    return Semantics(
      label: 'Loading',
      liveRegion: true,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(pad),
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (_, i) => FsCard.flat(
          child: Row(
            children: [
              const FsSkeletonBox(width: 40, height: 40, radius: AppRadius.mdAll),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(
                      widthFactor: i.isEven ? 0.6 : 0.45,
                      child: const FsSkeletonBox(height: 12),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FractionallySizedBox(
                      widthFactor: i.isEven ? 0.8 : 0.7,
                      child: const FsSkeletonBox(height: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FsSkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius radius;

  const FsSkeletonBox({super.key, this.width, required this.height, this.radius = AppRadius.smAll});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: AppColors.skeleton, borderRadius: radius),
    );
  }
}
