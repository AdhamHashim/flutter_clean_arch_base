import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../network/error/failures.dart';
import '../../../config/res/config_imports.dart';

/// Shows a Failure with its message and a retry action.
class AppErrorHandler extends StatelessWidget {
  const AppErrorHandler({
    super.key,
    required this.failure,
    this.onRetry,
    this.compact = false,
  });

  final Failure failure;
  final VoidCallback? onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (failure is CancelledFailure) return const SizedBox.shrink();

    final icon = _iconFor(failure);
    final message = failure.userMessage;
    final showRetry = failure.retryable && onRetry != null;

    if (compact) {
      return Semantics(
        container: true,
        liveRegion: true,
        label: message,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: Theme.of(context).colorScheme.error),
            const SizedBox(width: 8),
            Flexible(child: Text(message)),
            if (showRetry) ...[
              const SizedBox(width: 8),
              TextButton(onPressed: onRetry, child: Text(LocaleKeys.retry)),
            ],
          ],
        ),
      );
    }

    return Semantics(
      container: true,
      liveRegion: true,
      label: message,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (showRetry) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: Text(LocaleKeys.retry)),
            ],
          ],
        ),
      ),
    );
  }

  static IconData _iconFor(Failure f) => switch (f) {
    NetworkFailure() => AppIcons.wifiOffRounded,
    TimeoutFailure() => AppIcons.timerOffOutlined,
    UnauthorizedFailure() => AppIcons.lockOutline,
    PermissionFailure() => AppIcons.blockOutlined,
    NotFoundFailure() => AppIcons.searchOffRounded,
    MaintenanceFailure() => AppIcons.constructionRounded,
    RateLimitFailure() => AppIcons.speedOutlined,
    PayloadTooLargeFailure() => AppIcons.attachFileOutlined,
    ValidationFailure() => AppIcons.ruleOutlined,
    BadCertificateFailure() => AppIcons.gppBadOutlined,
    ParseFailure() ||
    UnknownFailure() ||
    ServerFailure() => AppIcons.errorOutlineRounded,
    ConflictFailure() => AppIcons.mergeTypeOutlined,
    NeedActiveFailure() => AppIcons.markEmailUnreadOutlined,
    BlockedFailure() => AppIcons.noAccountsOutlined,
    CancelledFailure() => AppIcons.closeRounded,
  };
}
