import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/ritu_theme.dart';

const _stateCurve = Cubic(0.2, 0.8, 0.2, 1);

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.95,
    this.semanticLabel,
    this.hitTestBehavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final String? semanticLabel;
  final HitTestBehavior hitTestBehavior;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final child = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        behavior: widget.hitTestBehavior,
        onTap: widget.onTap,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        child: AnimatedScale(
          scale: enabled && _pressed ? widget.pressedScale : 1,
          duration: const Duration(milliseconds: 150),
          curve: _stateCurve,
          child: widget.child,
        ),
      ),
    );
    if (widget.semanticLabel == null) return child;
    return Semantics(button: true, label: widget.semanticLabel, child: child);
  }
}

class RituCard extends StatelessWidget {
  const RituCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(RituSpacing.md),
    this.radius = RituRadii.xl,
    this.color = RituColors.surfaceContainerLowest,
    this.shadow = RituShadows.sm,
    this.border,
    this.width,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color color;
  final List<BoxShadow> shadow;
  final BoxBorder? border;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow,
        border: border,
      ),
      child: child,
    );
  }
}

class RituPill extends StatelessWidget {
  const RituPill({
    super.key,
    required this.label,
    this.textStyle = RituText.labelSm,
    this.padding = const EdgeInsets.symmetric(
      horizontal: RituSpacing.md,
      vertical: RituSpacing.xs,
    ),
    this.backgroundColor = RituColors.surfaceContainerLowest,
    this.foregroundColor = RituColors.onSurfaceVariant,
    this.leading,
    this.trailing,
    this.gap = RituSpacing.xs,
    this.shadow = true,
    this.border,
  });

  final String label;
  final TextStyle textStyle;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Color foregroundColor;
  final Widget? leading;
  final Widget? trailing;
  final double gap;
  final bool shadow;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(RituRadii.full),
        boxShadow: shadow ? RituShadows.sm : null,
        border: border,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, SizedBox(width: gap)],
          Text(label, style: textStyle.copyWith(color: foregroundColor)),
          if (trailing != null) ...[SizedBox(width: gap), trailing!],
        ],
      ),
    );
  }
}

class RituIcon extends StatelessWidget {
  const RituIcon(
    this.icon, {
    super.key,
    this.size = 16,
    this.color = RituColors.onSurface,
    this.fill = 0,
    this.weight,
    this.grade,
    this.opticalSize,
  });

  final IconData icon;
  final double size;
  final Color color;
  final double fill;
  final double? weight;
  final double? grade;
  final double? opticalSize;

  @override
  Widget build(BuildContext context) {
    return Icon(
      icon,
      size: size,
      color: color,
      fill: fill,
      weight: weight,
      grade: grade,
      opticalSize: opticalSize,
    );
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.backgroundColor = RituColors.surfaceVariant,
    this.iconColor = RituColors.primary,
    this.size = 40,
    this.iconSize = 16,
    this.radius = RituRadii.md,
    this.fill = 0,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final double size;
  final double iconSize;
  final double radius;
  final double fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: RituIcon(icon, size: iconSize, color: iconColor, fill: fill),
    );
  }
}

class IconCircleButton extends StatelessWidget {
  const IconCircleButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onTap,
    this.iconSize = 15,
    this.iconColor = RituColors.onSurface,
    this.size = 40,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final double iconSize;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: semanticLabel,
      child: Pressable(
        onTap: onTap,
        semanticLabel: semanticLabel,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: RituColors.surfaceContainerLowest,
            shape: BoxShape.circle,
            boxShadow: RituShadows.sm,
          ),
          alignment: Alignment.center,
          child: RituIcon(icon, size: iconSize, color: iconColor),
        ),
      ),
    );
  }
}

class SecondaryPillButton extends StatelessWidget {
  const SecondaryPillButton({
    super.key,
    required this.label,
    this.onTap,
    this.textStyle = RituText.labelSm,
  });

  final String label;
  final VoidCallback? onTap;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: RituPill(label: label, textStyle: textStyle),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon = Symbols.arrow_forward,
    this.iconLeading = false,
    this.enabled = true,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool iconLeading;
  final bool enabled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconWidget = icon == null
        ? null
        : RituIcon(icon!, size: 16, color: RituColors.primaryContainer);
    return Pressable(
      onTap: enabled ? onTap : null,
      semanticLabel: semanticLabel ?? label,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: RituSpacing.xl,
            vertical: RituSpacing.md,
          ),
          decoration: BoxDecoration(
            color: RituColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(RituRadii.full),
            boxShadow: RituShadows.md,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconLeading && iconWidget != null) ...[
                iconWidget,
                const SizedBox(width: RituSpacing.sm),
              ],
              Text(label, style: RituText.labelLg),
              if (!iconLeading && iconWidget != null) ...[
                const SizedBox(width: RituSpacing.sm),
                iconWidget,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class RituChip extends StatelessWidget {
  const RituChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.textStyle = RituText.labelLg,
    this.padding = const EdgeInsets.symmetric(
      horizontal: RituSpacing.md,
      vertical: RituSpacing.sm,
    ),
    this.tabularNums = false,
    this.selectedBackgroundColor = RituColors.primaryContainer,
    this.selectedForegroundColor = RituColors.onPrimaryContainer,
    this.backgroundColor = RituColors.surfaceContainerLowest,
    this.foregroundColor = RituColors.onSurface,
    this.shadow = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final TextStyle textStyle;
  final EdgeInsetsGeometry padding;
  final bool tabularNums;
  final Color selectedBackgroundColor;
  final Color selectedForegroundColor;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final style = textStyle.copyWith(
      color: selected ? selectedForegroundColor : foregroundColor,
      fontFeatures: tabularNums ? const [FontFeature.tabularFigures()] : null,
    );
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: _stateCurve,
        padding: padding,
        decoration: BoxDecoration(
          color: selected ? selectedBackgroundColor : backgroundColor,
          borderRadius: BorderRadius.circular(RituRadii.full),
          boxShadow: shadow ? RituShadows.sm : null,
        ),
        child: Text(label, style: style),
      ),
    );
  }
}

class RituStatusBadge extends StatelessWidget {
  const RituStatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.padding = const EdgeInsets.symmetric(
      horizontal: RituSpacing.md,
      vertical: RituSpacing.xs,
    ),
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return RituPill(
      label: label,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      padding: padding,
      shadow: false,
    );
  }
}

class RituProgressBar extends StatelessWidget {
  const RituProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color = RituColors.primaryContainer,
    this.backgroundColor = RituColors.surfaceVariant,
  });

  final double value;
  final double height;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(RituRadii.full),
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: backgroundColor)),
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: value.clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(RituRadii.full),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RituToggle extends StatelessWidget {
  const RituToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: _stateCurve,
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(RituSpacing.xs),
          decoration: BoxDecoration(
            color: value
                ? RituColors.primaryContainer
                : RituColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(RituRadii.full),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 150),
            curve: _stateCurve,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: value
                    ? RituColors.onPrimary
                    : RituColors.surfaceContainerLowest,
                shape: BoxShape.circle,
                boxShadow: RituShadows.sm,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RituRadioCard extends StatelessWidget {
  const RituRadioCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: _stateCurve,
        padding: const EdgeInsets.all(RituSpacing.md),
        decoration: BoxDecoration(
          color: RituColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(RituRadii.xl),
          boxShadow: RituShadows.sm,
          border: Border.all(
            color: selected ? RituColors.primaryContainer : Colors.transparent,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? RituColors.primary : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? RituColors.primary
                      : RituColors.outlineVariant,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: selected
                  ? Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: RituColors.onPrimary,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: RituSpacing.md),
            Expanded(child: Text(label, style: RituText.bodyLg)),
          ],
        ),
      ),
    );
  }
}

class RituInputField extends StatelessWidget {
  const RituInputField({
    super.key,
    this.controller,
    this.hintText,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.style = RituText.bodyLg,
    this.autofocus = false,
    this.obscureText = false,
    this.enabled = true,
  });

  final TextEditingController? controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextStyle style;
  final bool autofocus;
  final bool obscureText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final decoration = InputDecoration(
      isDense: true,
      hintText: hintText,
      hintStyle: style.copyWith(color: RituColors.outline),
      filled: true,
      fillColor: RituColors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: RituSpacing.md,
        vertical: RituSpacing.sm,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(RituRadii.lg),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(RituRadii.lg),
        borderSide: BorderSide.none,
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(RituRadii.lg),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(RituRadii.lg),
        borderSide: const BorderSide(color: RituColors.primary, width: 2),
      ),
    );
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      obscureText: obscureText,
      enabled: enabled,
      style: style.copyWith(color: RituColors.onSurface),
      cursorColor: RituColors.primary,
      decoration: decoration,
    );
  }
}

class RituLabeledField extends StatelessWidget {
  const RituLabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RituCard(
      padding: const EdgeInsets.all(RituSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: RituText.labelSm.copyWith(
              color: RituColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: RituSpacing.xs),
          child,
        ],
      ),
    );
  }
}

class RituTextArea extends StatelessWidget {
  const RituTextArea({
    super.key,
    this.controller,
    this.hintText,
    this.minLines = 3,
    this.maxLines = 3,
  });

  final TextEditingController? controller;
  final String? hintText;
  final int minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: RituColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(RituRadii.xl),
        boxShadow: RituShadows.sm,
      ),
      child: TextField(
        controller: controller,
        minLines: minLines,
        maxLines: maxLines,
        style: RituText.bodyMd.copyWith(color: RituColors.onSurface),
        cursorColor: RituColors.primary,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: RituText.bodyMd.copyWith(color: RituColors.outline),
          contentPadding: const EdgeInsets.all(RituSpacing.md),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(RituRadii.xl),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(RituRadii.xl),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(RituRadii.xl),
            borderSide: const BorderSide(color: RituColors.primary, width: 2),
          ),
        ),
      ),
    );
  }
}
