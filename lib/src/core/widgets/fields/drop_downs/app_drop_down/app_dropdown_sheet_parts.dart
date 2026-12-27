part of 'app_dropdown.dart';

class _PaginatedSingleSheet<T> extends StatelessWidget {
  const _PaginatedSingleSheet({
    required this.owner,
    required this.cubit,
    required this.scrollCtrl,
  });

  final _AppDropdownState<T> owner;
  final PaginatedAsyncCubit<T> cubit;
  final ScrollController scrollCtrl;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PaginatedAsyncCubit<T>, PaginatedState<T>>(
      bloc: cubit,
      builder: (_, state) {
        if (state.isFirstLoad) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.isInitialError) {
          return _PaginatedError<T>(owner: owner, cubit: cubit, state: state);
        }
        return Column(
          children: [
            if (owner.widget.showSearchBox) _SearchBox<T>(owner: owner),
            Expanded(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: owner._searchController,
                builder: (_, _, _) {
                  owner._fillShortList(scrollCtrl, cubit, state);
                  return _SingleSelectList<T>(
                    owner: owner,
                    items: owner._filterLoaded(state.data.items),
                    scrollController: scrollCtrl,
                    isLoadingMore: state.isLoadingMore,
                  );
                },
              ),
            ),
            if (state.hasInlineError)
              _PaginationRetry<T>(owner: owner, cubit: cubit),
          ],
        );
      },
    );
  }
}

class _PaginatedMultiSheet<T> extends StatelessWidget {
  const _PaginatedMultiSheet({
    required this.owner,
    required this.cubit,
    required this.scrollCtrl,
  });

  final _AppDropdownState<T> owner;
  final PaginatedAsyncCubit<T> cubit;
  final ScrollController scrollCtrl;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PaginatedAsyncCubit<T>, PaginatedState<T>>(
      bloc: cubit,
      builder: (_, state) {
        if (state.isFirstLoad) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.isInitialError) {
          return _PaginatedError<T>(owner: owner, cubit: cubit, state: state);
        }
        return Column(
          children: [
            if (owner.widget.showSearchBox) _SearchBox<T>(owner: owner),
            Expanded(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: owner._searchController,
                builder: (_, _, _) {
                  owner._fillShortList(scrollCtrl, cubit, state);
                  return _MultiSelectList<T>(
                    owner: owner,
                    items: owner._filterLoaded(state.data.items),
                    scrollController: scrollCtrl,
                    isLoadingMore: state.isLoadingMore,
                  );
                },
              ),
            ),
            if (state.hasInlineError)
              _PaginationRetry<T>(owner: owner, cubit: cubit),
          ],
        );
      },
    );
  }
}

class _PaginatedError<T> extends StatelessWidget {
  const _PaginatedError({
    required this.owner,
    required this.cubit,
    required this.state,
  });

  final _AppDropdownState<T> owner;
  final PaginatedAsyncCubit<T> cubit;
  final PaginatedState<T> state;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppPadding.pH16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.errorOutline, color: AppColors.error, size: 40.h),
            SizedBox(height: AppPadding.pH8),
            Text(
              state.failure?.userMessage ?? LocaleKeys.exceptionError,
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: () => cubit.fetchInitialData(
                filterKey: owner.widget.paginationFilterKey,
              ),
              child: Text(LocaleKeys.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaginationRetry<T> extends StatelessWidget {
  const _PaginationRetry({required this.owner, required this.cubit});

  final _AppDropdownState<T> owner;
  final PaginatedAsyncCubit<T> cubit;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: TextButton.icon(
        onPressed: cubit.loadMore,
        icon: const Icon(AppIcons.refresh),
        label: Text(LocaleKeys.retry),
      ),
    );
  }
}

class _SearchBox<T> extends StatelessWidget {
  const _SearchBox({required this.owner});

  final _AppDropdownState<T> owner;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppPadding.pH16,
        vertical: AppPadding.pH8,
      ),
      child: DefaultTextField(
        title: LocaleKeys.search,
        suffixIcon: AppAssets.svg.baseSvg.search.svg(),
        controller: owner._searchController,
        inputType: TextInputType.text,
        action: TextInputAction.search,
        validator: (value) => Validators.noValidate(value ?? ''),
      ),
    );
  }
}

class _HeaderMessage<T> extends StatelessWidget {
  const _HeaderMessage({required this.owner});

  final _AppDropdownState<T> owner;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: AppPadding.pH16,
        vertical: AppPadding.pH8,
      ),
      padding: EdgeInsets.all(AppPadding.pH12),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8.r)),
      child: Column(
        children: [
          Text(
            owner.widget.hint ?? '',
            style: context.textStyle.s16.bold.setColor(
              Theme.of(context).colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4.h),
          Text(
            owner.widget.customHeaderMessage!,
            style: context.textStyle.s12.regular.setColor(
              Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
