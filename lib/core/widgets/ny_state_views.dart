import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../theme/app_theme.dart';
import 'ny_surface.dart';

/// Consistent New York empty-state view with a single clear next action.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: cs.muted,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: cs.border),
                ),
                child: Icon(icon, size: 24, color: cs.foreground),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: cs.foreground,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: cs.mutedForeground,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                PrimaryButton(
                  onPressed: onAction,
                  leading: const Icon(LucideIcons.plus, size: 16),
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Consistent New York error-state view with recovery retry action.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final danger = AppTheme.danger(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.dangerSoft(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.dangerBorder(context)),
                ),
                child: Icon(LucideIcons.triangleAlert, size: 22, color: danger),
              ),
              const SizedBox(height: 14),
              Text(
                'Something went wrong',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: cs.foreground,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: cs.mutedForeground),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                OutlineButton(
                  onPressed: onRetry,
                  leading: const Icon(LucideIcons.refreshCw, size: 15),
                  child: const Text('Try Again'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Standard centered loading indicator in shadcn style.
class NyLoadingView extends StatelessWidget {
  const NyLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator(size: 26));
  }
}

/// Handles loading, error, and null-not-found scaffolding around an `AsyncValue`.
class NyAsyncScaffold<T> extends StatelessWidget {
  const NyAsyncScaffold({
    super.key,
    required this.value,
    required this.title,
    required this.builder,
    this.notFoundMessage = 'Item not found.',
    this.onRetry,
    this.showBack = true,
  });

  final AsyncValue<T?> value;
  final String title;
  final Widget Function(T data) builder;
  final String notFoundMessage;
  final VoidCallback? onRetry;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => const Scaffold(child: NyLoadingView()),
      error: (err, _) => Scaffold(
        headers: [NyHeaderBar(title: title, showBack: showBack)],
        child: ErrorStateView(message: err.toString(), onRetry: onRetry),
      ),
      data: (data) {
        if (data == null) {
          return Scaffold(
            headers: [NyHeaderBar(title: title, showBack: showBack)],
            child: ErrorStateView(message: notFoundMessage, onRetry: onRetry),
          );
        }
        return builder(data);
      },
    );
  }
}
