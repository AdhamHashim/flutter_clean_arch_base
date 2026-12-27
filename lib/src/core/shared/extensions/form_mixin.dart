import 'package:cupertino_ui/cupertino_ui.dart';

import 'auto_scrolll_validation_extention.dart';

/// Form key plus validate, scroll to error and reset for a form view.
mixin FormMixin {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  /// Returns `true` when form is valid.
  bool validate() => formKey.currentState?.validate() ?? false;

  /// Validates and auto-scrolls to the first invalid field.
  bool validateAndScroll() => formKey.validateAndScroll();

  void clearValidate() => formKey.currentState?.reset();
}
