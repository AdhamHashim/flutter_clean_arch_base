import 'package:material_ui/material_ui.dart';

/// Shown when a critical startup task failed. It depends on nothing that
/// startup sets up (no translations, theme or services), so its text is
/// written here in both languages.
class StartupFailureApp extends StatefulWidget {
  const StartupFailureApp({super.key, required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  State<StartupFailureApp> createState() => _StartupFailureAppState();
}

class _StartupFailureAppState extends State<StartupFailureApp> {
  final ValueNotifier<bool> _retrying = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _retrying.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    if (_retrying.value) return;
    _retrying.value = true;
    try {
      await widget.onRetry();
    } finally {
      // A successful retry replaces this app, which disposes the notifier.
      if (mounted) _retrying.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'تعذر تشغيل التطبيق.\nThe app could not start.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<bool>(
                    valueListenable: _retrying,
                    builder: (_, retrying, _) => FilledButton(
                      onPressed: retrying ? null : _retry,
                      child: retrying
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('إعادة المحاولة / Retry'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
