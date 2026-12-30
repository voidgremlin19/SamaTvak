import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../navigation/ritu_routes.dart';
import '../state/ritu_controller.dart';
import '../state/ritu_scope.dart';
import '../theme/ritu_theme.dart';
import 'aurora_background.dart';
import 'ritu_scaffold.dart';
import 'ritu_widgets.dart';

class RituPlainIconButton extends StatelessWidget {
  const RituPlainIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onTap,
    this.iconSize = 16,
    this.size = 40,
    this.color,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final double iconSize;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: semanticLabel,
      child: Pressable(
        onTap: onTap,
        semanticLabel: semanticLabel,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: RituIcon(icon, size: iconSize, color: color),
          ),
        ),
      ),
    );
  }
}

class RituPillCta extends StatelessWidget {
  const RituPillCta({
    super.key,
    required this.label,
    this.icon = Symbols.arrow_forward,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: RituSpacing.xl,
          vertical: RituSpacing.md,
        ),
        decoration: BoxDecoration(
          color: context.ritu.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(RituRadii.full),
          boxShadow: RituShadows.sm,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: RituSpacing.sm,
          children: [
            Text(label, style: RituText.labelLg),
            RituIcon(icon, size: 16, color: context.ritu.primaryContainer),
          ],
        ),
      ),
    );
  }
}

class RituDivider extends StatelessWidget {
  const RituDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 1,
      child: ColoredBox(color: context.ritu.surfaceVariant),
    );
  }
}

class RituDataGate extends StatelessWidget {
  const RituDataGate({
    super.key,
    required this.builder,
    this.aurora = AuroraScene.today,
    this.tab,
  });

  final Widget Function(BuildContext context, RituController controller)
  builder;
  final AuroraScene aurora;
  final RituTab? tab;

  @override
  Widget build(BuildContext context) {
    final controller = RituScope.of(context);
    if (controller.user != null) return builder(context, controller);

    if (controller.initialized && !controller.hasSession) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.of(context)
            .pushNamedAndRemoveUntil(RituRoutes.signup, (route) => false);
      });
    } else if (controller.user == null &&
        controller.error != null &&
        !controller.isLoading) {
      return RituScaffold(
        aurora: aurora,
        tab: tab,
        center: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: RituSpacing.md,
          children: [
            const IconBadge(icon: Symbols.cloud_off, size: 48, iconSize: 22),
            Text(controller.error!, textAlign: TextAlign.center),
            SecondaryPillButton(
              label: 'Try again',
              onTap: controller.refreshAll,
            ),
          ],
        ),
        children: const [],
      );
    }

    return RituScaffold(
      aurora: aurora,
      tab: tab,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: RituSpacing.md,
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: context.ritu.primaryContainer,
            ),
          ),
          Text('Loading your rhythm', style: RituText.bodyMd),
        ],
      ),
      children: const [],
    );
  }
}

void showRituSnack(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  final dark = Theme.of(context).brightness == Brightness.dark;
  final palette = context.ritu;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: RituText.bodyMd.copyWith(
          color: dark ? palette.onSurface : palette.surface,
        ),
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark
          ? palette.surfaceContainerHigh
          : palette.onSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RituRadii.md),
      ),
      margin: const EdgeInsets.all(RituSpacing.md),
    ),
  );
}
