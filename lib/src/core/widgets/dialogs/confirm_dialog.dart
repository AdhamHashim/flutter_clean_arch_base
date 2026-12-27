import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../config/res/config_imports.dart';
import '../../shared/extensions/context_extension.dart';
import '../../shared/extensions/text_style_extensions.dart';
import '../buttons/app_button.dart';
import '../pickers/custom_dialog.dart';

/// A confirmation that runs a request: the dialog stays open with a loading
/// button until [onConfirm] finishes. Return true to close it, false to keep it
/// open after showing the failure. Resolves to true only when confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required Future<bool> Function() onConfirm,
  String? message,
  String? confirmLabel,
  bool destructive = false,
}) async {
  final done = await showCustomDialog<bool>(
    context,
    barrierDismissible: false,
    child: ConfirmDialogBody(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      destructive: destructive,
      onConfirm: onConfirm,
    ),
  );
  return done ?? false;
}

/// The content of [showConfirmDialog]; Back and Cancel wait for the request.
class ConfirmDialogBody extends StatefulWidget {
  const ConfirmDialogBody({
    super.key,
    required this.title,
    required this.onConfirm,
    this.message,
    this.confirmLabel,
    this.destructive = false,
  });

  final String title;
  final String? message;
  final String? confirmLabel;
  final bool destructive;
  final Future<bool> Function() onConfirm;

  @override
  State<ConfirmDialogBody> createState() => _ConfirmDialogBodyState();
}

class _ConfirmDialogBodyState extends State<ConfirmDialogBody> {
  final ValueNotifier<bool> _running = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _running.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    _running.value = true;
    var close = false;
    try {
      close = await widget.onConfirm();
    } finally {
      if (mounted) _running.value = false;
    }
    if (close && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _running,
      builder: (context, running, _) => PopScope(
        canPop: !running,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: context.textStyle.s16.bold,
            ),
            if (widget.message != null) ...[
              SizedBox(height: AppPadding.pH10),
              Text(
                widget.message!,
                textAlign: TextAlign.center,
                style: context.textStyle.s14,
              ),
            ],
            SizedBox(height: AppPadding.pH20),
            AppButton(
              label: widget.confirmLabel ?? LocaleKeys.confirm,
              variant: widget.destructive
                  ? AppButtonVariant.destructive
                  : AppButtonVariant.primary,
              onPressed: _confirm,
            ),
            SizedBox(height: AppPadding.pH10),
            AppButton(
              label: LocaleKeys.cancel,
              variant: AppButtonVariant.text,
              onPressed: running
                  ? null
                  : () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}
