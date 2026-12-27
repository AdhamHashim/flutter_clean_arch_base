part of 'app_dropdown.dart';

class _SingleSelectList<T> extends StatelessWidget {
  const _SingleSelectList({
    required this.owner,
    required this.items,
    this.scrollController,
    this.isLoadingMore = false,
  });

  final _AppDropdownState<T> owner;
  final List<T> items;
  final ScrollController? scrollController;
  final bool isLoadingMore;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && !isLoadingMore) return _EmptyState<T>(owner: owner);
    return ListView.separated(
      controller: scrollController,
      padding: EdgeInsets.symmetric(
        horizontal: AppPadding.pH16,
        vertical: 10.h,
      ),
      itemCount: items.length + (isLoadingMore ? 1 : 0),
      separatorBuilder: (_, _) => SizedBox(height: 12.h),
      itemBuilder: (_, i) {
        if (isLoadingMore && i == items.length) {
          return Padding(
            padding: EdgeInsets.all(AppPadding.pH12),
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        return ValueListenableBuilder<T?>(
          valueListenable: owner._singleSelectedNotifier,
          builder: (_, selected, _) {
            final isSelected =
                selected != null && owner._sameItem(items[i], selected);
            return DropdownItemTile(
              label: owner.widget.itemAsString(items[i]),
              selected: isSelected,
              itemHeight: owner.widget.itemHeight,
              onTap: () => owner._singleSelectedNotifier.value = items[i],
              trailing: DropdownRadio(selected: isSelected),
            );
          },
        );
      },
    );
  }
}

class _MultiSelectList<T> extends StatelessWidget {
  const _MultiSelectList({
    required this.owner,
    required this.items,
    this.scrollController,
    this.isLoadingMore = false,
  });

  final _AppDropdownState<T> owner;
  final List<T> items;
  final ScrollController? scrollController;
  final bool isLoadingMore;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty &&
        owner._searchController.text.isEmpty &&
        !owner.widget.showSelectAll &&
        !isLoadingMore) {
      return _EmptyState<T>(owner: owner);
    }
    final extraCount =
        (owner.widget.showSelectAll ? 1 : 0) + (isLoadingMore ? 1 : 0);
    return ListView.separated(
      controller: scrollController,
      padding: EdgeInsets.symmetric(
        horizontal: AppPadding.pH16,
        vertical: 10.h,
      ),
      itemCount: items.length + extraCount,
      separatorBuilder: (_, _) => SizedBox(height: 12.h),
      itemBuilder: (_, i) {
        if (owner.widget.showSelectAll && i == 0) {
          return _SelectAllTile<T>(owner: owner, filteredItems: items);
        }
        final itemIndex = owner.widget.showSelectAll ? i - 1 : i;
        if (isLoadingMore && itemIndex == items.length) {
          return Padding(
            padding: EdgeInsets.all(AppPadding.pH12),
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        if (itemIndex >= items.length) return const SizedBox.shrink();
        return _MultiSelectTile<T>(owner: owner, item: items[itemIndex]);
      },
    );
  }
}

class _SelectAllTile<T> extends StatelessWidget {
  const _SelectAllTile({required this.owner, required this.filteredItems});

  final _AppDropdownState<T> owner;
  final List<T> filteredItems;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<T>>(
      valueListenable: owner._multiSelectedNotifier,
      builder: (_, selected, _) {
        final isAllSelected =
            filteredItems.isNotEmpty &&
            filteredItems.every((item) => owner._containsItem(selected, item));

        return DropdownItemTile(
          label: owner.widget.selectAllText ?? LocaleKeys.selectAll,
          selected: isAllSelected,
          itemHeight: owner.widget.itemHeight,
          trailing: DropdownCheckbox(selected: isAllSelected),
          onTap: () {
            final next = List<T>.from(owner._multiSelectedNotifier.value);
            if (isAllSelected) {
              next.removeWhere(
                (item) => filteredItems.any(
                  (filtered) => owner._sameItem(item, filtered),
                ),
              );
            } else {
              for (final item in filteredItems) {
                if (owner._containsItem(next, item)) continue;
                if (owner.widget.maxSelectableItems == null ||
                    next.length < owner.widget.maxSelectableItems!) {
                  next.add(item);
                }
              }
            }
            owner._multiSelectedNotifier.value = next;
          },
        );
      },
    );
  }
}

class _MultiSelectTile<T> extends StatelessWidget {
  const _MultiSelectTile({required this.owner, required this.item});

  final _AppDropdownState<T> owner;
  final T item;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<T>>(
      valueListenable: owner._multiSelectedNotifier,
      builder: (_, selected, _) {
        final isSelected = owner._containsItem(selected, item);
        final canSelect =
            owner.widget.maxSelectableItems == null ||
            selected.length < owner.widget.maxSelectableItems! ||
            isSelected;
        return DropdownItemTile(
          label: owner.widget.itemAsString(item),
          selected: isSelected,
          enabled: canSelect,
          itemHeight: owner.widget.itemHeight,
          trailing: DropdownCheckbox(selected: isSelected),
          onTap: () {
            final next = List<T>.from(selected);
            if (isSelected) {
              next.removeWhere((value) => owner._sameItem(value, item));
            } else {
              next.add(item);
            }
            owner._multiSelectedNotifier.value = next;
          },
        );
      },
    );
  }
}

class _EmptyState<T> extends StatelessWidget {
  const _EmptyState({required this.owner});

  final _AppDropdownState<T> owner;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        owner._searchController.text.isNotEmpty
            ? LocaleKeys.noResultFound
            : LocaleKeys.noOptionsFound,
        style: context.textStyle.s14.regular.setHintColor,
      ),
    );
  }
}
