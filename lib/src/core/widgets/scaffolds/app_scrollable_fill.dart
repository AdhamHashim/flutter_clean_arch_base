import 'package:material_ui/material_ui.dart';

/// Makes a fixed body (empty, error, spinner) pullable: it fills the viewport
/// and scrolls, which is what a `RefreshIndicator` needs.
class AppScrollableFill extends StatelessWidget {
  const AppScrollableFill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
  }
}
