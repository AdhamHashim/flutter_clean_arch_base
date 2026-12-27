import 'package:material_ui/material_ui.dart';

import '../../config/res/config_imports.dart';

/// An icon or button with a count badge (cart, notifications).
class BadgeIconWidget extends StatelessWidget {
  final Widget child;
  final int badgeCount;
  final Color badgeColor;
  final Color textColor;

  const BadgeIconWidget({
    super.key,
    required this.child,
    required this.badgeCount,
    this.badgeColor = AppColors.error,
    this.textColor = AppColors.white,
  });

  @override
  Widget build(BuildContext context) {
    if (badgeCount <= 0) return child;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        PositionedDirectional(
          end: -6,
          top: -6,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: badgeColor,
              shape: BoxShape.circle,
            ),
            constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
            child: Text(
              badgeCount > 99 ? '99+' : badgeCount.toString(),
              style: TextStyle(
                color: textColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
