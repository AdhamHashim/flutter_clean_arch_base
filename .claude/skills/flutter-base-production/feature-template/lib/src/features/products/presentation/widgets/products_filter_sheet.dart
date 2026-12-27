part of '../imports/products_imports.dart';

/// Content of the status filter sheet, shown with [showDefaultBottomSheet].
class _ProductsFilterSheetBody extends StatelessWidget {
  const _ProductsFilterSheetBody({required this.current});

  final ProductStatus? current;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  LocaleKeys.productsFilterByStatus,
                  style: const TextStyle().setMainTextColor.s14.semiBold,
                ),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(context)
                        .pop(const ProductsStatusFilterCleared()),
                child: Text(
                  LocaleKeys.productsClear,
                  style: const TextStyle().setPrimaryColor.s13.medium,
                ),
              ),
            ],
          ).paddingSymmetric(horizontal: AppPadding.pW16),
          const Divider(),
          // Material 3: a single `RadioGroup` owns the selection; child
          // `RadioListTile`s just declare their `value`.
          RadioGroup<ProductStatus>(
            groupValue: current,
            onChanged: (s) {
              if (s == null) return;
              Navigator.of(context).pop(ProductsStatusFilterSelected(s));
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final status in ProductStatus.values)
                  if (status != ProductStatus.unknown)
                    RadioListTile<ProductStatus>(
                      value: status,
                      title: Text(
                        _productStatusLabel(status),
                        style: const TextStyle().setMainTextColor.s13.regular,
                      ),
                    ),
              ],
            ),
          ),
        ],
      ).paddingSymmetric(vertical: AppPadding.pH12),
    );
  }
}
