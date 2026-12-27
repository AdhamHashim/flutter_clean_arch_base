import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../dropdown_layout.dart';

/// Radio circle used in single-select dropdowns.
class DropdownRadio extends StatelessWidget {
  const DropdownRadio({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: DropdownLayout.selectionWidgetSize.w,
      height: DropdownLayout.selectionWidgetSize.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? Theme.of(context).colorScheme.secondary
              : Theme.of(context).colorScheme.outlineVariant,
          width: DropdownLayout.radioBorderWidth,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: DropdownLayout.radioInnerSize.w,
                height: DropdownLayout.radioInnerSize.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
            )
          : null,
    );
  }
}
