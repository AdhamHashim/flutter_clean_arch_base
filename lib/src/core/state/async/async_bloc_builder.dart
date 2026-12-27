import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../network/error/failures.dart';
import '../../widgets/handling_views/app_error_handler.dart';
import '../../widgets/scaffolds/app_scrollable_fill.dart';
import 'async_cubit.dart';
import 'async_state.dart';

/// Renders an [AsyncCubit] state with one builder per branch.
/// Defaults: a centered spinner on loading and an [AppErrorHandler]
/// on failure.
///
/// When the cubit was filled with `load`, pull-to-refresh comes with it. The
/// data built by [builder] must then be scrollable (wrap a fixed body in
/// [AppScrollableFill]).
class AsyncBlocBuilder<C extends AsyncCubit<T>, T> extends StatelessWidget {
  const AsyncBlocBuilder({
    super.key,
    required this.builder,
    this.loadingBuilder,
    this.errorBuilder,
    this.initialBuilder,
    this.onRetry,
    this.enableRefresh = true,
  });

  final Widget Function(BuildContext, T data) builder;
  final Widget Function(BuildContext)? loadingBuilder;
  final Widget Function(BuildContext, Failure)? errorBuilder;
  final Widget Function(BuildContext)? initialBuilder;

  /// Defaults to asking the server again.
  final VoidCallback? onRetry;
  final bool enableRefresh;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<C, AsyncState<T>>(
      builder: (context, state) {
        final cubit = context.read<C>();
        final refreshable = enableRefresh && cubit.canRefresh;
        Widget fixed(Widget child) =>
            refreshable ? AppScrollableFill(child: child) : child;
        Widget loading() => fixed(
          loadingBuilder?.call(context) ??
              const Center(child: CircularProgressIndicator()),
        );
        Widget failed(Failure failure) => fixed(
          errorBuilder?.call(context, failure) ??
              AppErrorHandler(
                failure: failure,
                onRetry: onRetry ?? (cubit.canRefresh ? cubit.reload : null),
              ),
        );

        final content = switch (state) {
          AsyncInitial<T>() => fixed(
            initialBuilder?.call(context) ?? const SizedBox.shrink(),
          ),
          AsyncLoading<T>(:final previous) =>
            previous != null ? builder(context, previous) : loading(),
          AsyncSuccess<T>(:final data) => builder(context, data),
          AsyncFailure<T>(:final failure, :final previous) =>
            previous != null ? builder(context, previous) : failed(failure),
        };
        if (!refreshable) return content;

        return RefreshIndicator(
          onRefresh: cubit.refresh,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(physics: const AlwaysScrollableScrollPhysics()),
            child: content,
          ),
        );
      },
    );
  }
}
