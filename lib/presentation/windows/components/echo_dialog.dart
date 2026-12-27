import 'package:material_ui/material_ui.dart';

import '../theme/echo_windows_theme.dart';
import 'echo_pill_button.dart';

/// Smoked-glass confirmation modal styled after `dialog.echo-dialog` in
/// `E:\Echo\extension\src\styles\theme.css`.
Future<bool?> showEchoConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss dialog',
    barrierColor: const Color(0x8F020810),
    transitionDuration: EchoWindowsMotion.reduceMotion(context)
        ? Duration.zero
        : EchoWindowsMotion.standard,
    pageBuilder: (dialogContext, _, _) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: EchoDialogFrame(
            maxWidth: 390,
            title: title,
            actions: [
              EchoPillButton(
                label: cancelLabel,
                variant: EchoButtonVariant.ghost,
                compact: true,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              EchoPillButton(
                label: confirmLabel,
                variant: destructive
                    ? EchoButtonVariant.coralSolid
                    : EchoButtonVariant.primary,
                compact: true,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ],
            child: Text(
              message,
              style: EchoWindowsTypography.uiBody(
                size: 13.5,
                color: EchoWindowsColors.ink60,
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: EchoWindowsMotion.easeOut,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class EchoDialogFrame extends StatelessWidget {
  const EchoDialogFrame({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.maxWidth = 440,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: EchoWindowsColors.dialogBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: EchoWindowsColors.glassBorderStrong),
          boxShadow: const [
            BoxShadow(
              color: Color(0x8500060E),
              blurRadius: 48,
              offset: Offset(0, 18),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: EchoWindowsTypography.uiTitle(
                size: 17,
                color: EchoWindowsColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            child,
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    actions[i],
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
