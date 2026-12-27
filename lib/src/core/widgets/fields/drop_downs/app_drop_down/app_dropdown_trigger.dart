part of 'app_dropdown.dart';

extension _DropdownTrigger<T> on _AppDropdownState<T> {
  String _getDisplayText(
    dynamic value, {
    bool isLoading = false,
    bool isFailer = false,
  }) {
    // While loading the field renders normally (hint / current value); only
    // the arrow turns into a loader and the field is not tappable.
    if (isFailer) return LocaleKeys.exceptionError;

    if (widget.isMultiSelect) {
      final selected = value as List<T>? ?? [];
      if (selected.isEmpty) return widget.hint ?? LocaleKeys.selectAnOption;
      return selected.map(widget.itemAsString).join(', ');
    }

    if (value == null) return widget.hint ?? LocaleKeys.selectAnOption;
    return widget.itemAsString(value);
  }
}

class _Suffix<T> extends StatelessWidget {
  const _Suffix({
    required this.owner,
    this.isLoading = false,
    this.isFailer = false,
  });

  final _AppDropdownState<T> owner;
  final bool isLoading;
  final bool isFailer;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (isLoading) {
      child = SizedBox(
        key: const ValueKey('dropdown-loading'),
        width: DropdownLayout.selectionWidgetSize.w,
        height: DropdownLayout.selectionWidgetSize.h,
        child: CircularProgressIndicator(
          strokeWidth: DropdownLayout.loadingIndicatorStroke,
          color: Theme.of(context).colorScheme.secondary,
        ),
      );
    } else if (isFailer) {
      child = Icon(
        AppIcons.errorOutline,
        key: const ValueKey('dropdown-error'),
        color: AppColors.error,
        size: DropdownLayout.errorIconSize.h,
      );
    } else if (owner.widget.readonly) {
      child = const SizedBox.shrink(key: ValueKey('dropdown-none'));
    } else {
      child = KeyedSubtree(
        key: const ValueKey('dropdown-arrow'),
        child: AppAssets.svg.baseSvg.arrowDown.svg(
          colorFilter: ColorFilter.mode(
            owner.widget.suffixIconColor ??
                Theme.of(context).colorScheme.onSurfaceVariant,
            BlendMode.srcIn,
          ),
        ),
      );
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: child,
    );
  }
}

class _FieldChrome<T> extends StatelessWidget {
  const _FieldChrome({
    required this.owner,
    required this.state,
    required this.value,
  });

  final _AppDropdownState<T> owner;
  final FormFieldState<dynamic> state;
  final dynamic value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (owner.widget.label != null) ...[
          _FieldLabel<T>(owner: owner),
          SizedBox(height: AppSize.sH6),
        ],
        // When a paginated cubit is attached, react to its loading/error
        // state so the trigger shows a spinner / error icon automatically.
        if (owner.widget.paginatedCubit != null)
          BlocBuilder<PaginatedAsyncCubit<T>, PaginatedState<T>>(
            bloc: owner.widget.paginatedCubit,
            buildWhen: (prev, curr) => prev.status != curr.status,
            builder: (ctx, pState) => _Trigger<T>(
              owner: owner,
              state: state,
              value: value,
              overrideIsLoading: pState.isFirstLoad,
              overrideIsFailer: pState.isInitialError,
            ),
          )
        else
          _Trigger<T>(owner: owner, state: state, value: value),
        if (state.hasError && state.errorText != null)
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: DropdownLayout.errorTopGap.h,
              start: DropdownLayout.errorStartGap.w,
            ),
            child: Text(
              state.errorText!,
              style: context.textStyle.s12.regular.setColor(AppColors.error),
            ),
          ),
      ],
    );
  }
}

class _FieldLabel<T> extends StatelessWidget {
  const _FieldLabel({required this.owner});

  final _AppDropdownState<T> owner;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: owner.widget.label,
            style:
                owner.widget.labelTextStyle ??
                context.textStyle.s14.regular.setColor(
                  Theme.of(context).colorScheme.onSurface,
                ),
          ),
          if (owner.widget.isOptional)
            TextSpan(
              text: ' (${LocaleKeys.optional})',
              style: context.textStyle.s12.regular.setColor(
                Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _Trigger<T> extends StatelessWidget {
  const _Trigger({
    required this.owner,
    required this.state,
    required this.value,
    this.overrideIsLoading = false,
    this.overrideIsFailer = false,
  });

  final _AppDropdownState<T> owner;
  final FormFieldState<dynamic> state;
  final dynamic value;
  final bool overrideIsLoading;
  final bool overrideIsFailer;

  @override
  Widget build(BuildContext context) {
    final effectiveIsLoading = overrideIsLoading || owner.widget.isLoading;
    final effectiveIsFailer = overrideIsFailer || owner.widget.isFailer;
    final borderRadius =
        owner.widget.borderRadius ??
        BorderRadius.circular(DropdownLayout.fieldBorderRadius.r);
    return Container(
      height: owner.widget.height,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: state.hasError
            ? Border.all(
                width: 0.5,
                color: AppColors.error.withValues(alpha: 0.65),
              )
            : null,
      ),
      child: Semantics(
        button: true,
        enabled: !owner.widget.readonly && !effectiveIsLoading,
        label:
            owner.widget.semanticLabel ??
            owner.widget.label ??
            owner._getDisplayText(
              value,
              isLoading: effectiveIsLoading,
              isFailer: effectiveIsFailer,
            ),
        child: InkWell(
          focusNode: owner.widget.focusNode,
          autofocus: owner.widget.autofocus,
          borderRadius: borderRadius,
          onTap: owner.widget.readonly || effectiveIsLoading
              ? null
              : effectiveIsFailer && owner.widget.onRetry != null
              ? owner.widget.onRetry
              : () => owner._openSheet(state),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding:
                owner.widget.contentPadding ?? EdgeInsets.all(AppPadding.pH12),
            decoration: BoxDecoration(
              color: owner.widget.readonly
                  ? Theme.of(context).disabledColor.withValues(alpha: 0.12)
                  : owner.widget.fillColor ??
                        Theme.of(context).colorScheme.surfaceContainerLowest,
              borderRadius: borderRadius,
              border: Border.all(
                color: state.hasError
                    ? AppColors.error
                    : (owner.widget.isBordered
                          ? Theme.of(context).colorScheme.outlineVariant
                          : Colors.transparent),
                width: state.hasError ? 1.0 : 0.5,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    owner._getDisplayText(
                      value,
                      isLoading: effectiveIsLoading,
                      isFailer: effectiveIsFailer,
                    ),
                    overflow: TextOverflow.ellipsis,
                    style:
                        owner.widget.style ??
                        (owner._isValueEmpty(value)
                            ? (owner.widget.hintTextStyle ??
                                  context.textStyle.s12.regular.setColor(
                                    Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ))
                            : context.textStyle.s14.regular.setColor(
                                owner.widget.readonly
                                    ? Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant
                                    : Theme.of(context).colorScheme.onSurface,
                              )),
                  ),
                ),
                _Suffix<T>(
                  owner: owner,
                  isLoading: effectiveIsLoading,
                  isFailer: effectiveIsFailer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
