import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/res/config_imports.dart';
import '../../shared/extensions/text_style_extensions.dart';
import 'animated_button.dart';
import 'navigation_bar_entity.dart';
import '../responsive/app_content_bound.dart';

/// The bottom navigation bar of the main screen.
class CustomNavigationBar extends StatefulWidget {
  const CustomNavigationBar({
    super.key,
    required this.tabs,
    this.selectedIndex = 0,
    this.onTabChange,
  });

  final List<NavigationBarEntity> tabs;
  final int selectedIndex;
  final ValueChanged<int>? onTabChange;

  @override
  State<CustomNavigationBar> createState() => _CustomNavigationBarState();
}

class _CustomNavigationBarState extends State<CustomNavigationBar> {
  late final ValueNotifier<int> _selectedIndex;
  bool _isClickable = true;

  @override
  void initState() {
    super.initState();
    _selectedIndex = ValueNotifier<int>(widget.selectedIndex);
  }

  @override
  void dispose() {
    _selectedIndex.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CustomNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      _selectedIndex.value = widget.selectedIndex;
    }
  }

  void _handleTabPress(int index) {
    if (!_isClickable) return;

    _selectedIndex.value = index;
    _isClickable = false;

    widget.onTabChange?.call(index);

    Future.delayed(const Duration(milliseconds: 600), () {
      _isClickable = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
    return Container(
      height: AppSize.sH60,
      padding: EdgeInsets.all(AppPadding.pH8),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.outlineVariant,
            blurRadius: 0,
            offset: Offset(1, -.5),
          ),
        ],
      ),
      child: AppContentBound(
        child: ValueListenableBuilder<int>(
          valueListenable: _selectedIndex,
          builder: (context, selected, _) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (final (index, tab) in widget.tabs.indexed)
                _Tab(
                  tab: tab,
                  active: selected == index,
                  onPressed: () => _handleTabPress(index),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.tab,
    required this.active,
    required this.onPressed,
  });

  final NavigationBarEntity tab;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    context.locale;
    return Semantics(
      child: AnimatedButton(
        icon: tab.icon,
        text: Text(tab.text, style: const TextStyle().setWhiteColor.s13.medium),
        active: active,
        color: AppColors.brand,
        onPressed: onPressed,
      ),
    );
  }
}
