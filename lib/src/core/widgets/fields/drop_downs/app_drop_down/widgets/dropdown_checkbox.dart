import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../../config/res/config_imports.dart';
import '../dropdown_layout.dart';

/// Checkbox used in multi-select dropdowns.
class DropdownCheckbox extends StatelessWidget {
  const DropdownCheckbox({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: DropdownLayout.selectionWidgetSize.w,
      height: DropdownLayout.selectionWidgetSize.w,
      decoration: BoxDecoration(
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(
          DropdownLayout.checkboxBorderRadius.r,
        ),
        border: Border.all(
          color: selected
              ? Theme.of(context).colorScheme.secondary
              : Theme.of(context).colorScheme.outlineVariant,
          width: DropdownLayout.radioBorderWidth.w,
        ),
        color: selected
            ? Theme.of(context).colorScheme.secondary
            : Colors.transparent,
      ),
      child: selected
          ? Icon(
              AppIcons.check,
              size: DropdownLayout.checkboxIconSize.w,
              color: Theme.of(context).colorScheme.onSecondary,
            )
          : null,
    );
  }
}
