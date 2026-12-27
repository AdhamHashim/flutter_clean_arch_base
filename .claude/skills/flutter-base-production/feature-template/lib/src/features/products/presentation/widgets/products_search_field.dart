part of '../imports/products_imports.dart';

/// Bound to the [ProductsViewController]'s `searchController`.
///
/// Pumping each keystroke through `onSearch` (a `BehaviorSubject.add`
/// upstream) keeps debounce logic in one place — the screen's `initState`.
class _ProductsSearchField extends StatelessWidget {
  const _ProductsSearchField({required this.controller});

  final ProductsViewController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller.searchController,
      builder: (_, value, _) => DefaultTextField(
        controller: controller.searchController,
        action: TextInputAction.search,
        onChanged: (term) => controller.onSearch(term ?? ''),
        title: LocaleKeys.productsSearchHint,
        prefixIcon: IconWidget(
          icon: AppAssets.svg.baseSvg.search.path,
          height: AppSize.sH20,
        ).paddingAll(AppPadding.pH12),
        suffixIcon: value.text.isEmpty
            ? null
            : IconButton(
                icon: IconWidget(
                  icon: AppAssets.svg.baseSvg.dropDownClose.path,
                  height: AppSize.sH16,
                ),
                onPressed: controller.clearSearch,
              ),
        borderRadius: BorderRadius.circular(AppCircular.r12),
      ),
    ).paddingSymmetric(horizontal: AppPadding.pW12, vertical: AppPadding.pH8);
  }
}
