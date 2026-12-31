import 'dart:math' as math;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../navigation/ritu_routes.dart';
import '../theme/ritu_theme.dart';
import 'aurora_background.dart';
import 'ritu_widgets.dart';

enum RituTab { today, curve, shelf, settings }

class RituScaffold extends StatelessWidget {
  const RituScaffold({
    super.key,
    required this.aurora,
    required this.children,
    this.center,
    this.footer,
    this.tab,
    this.spacing = RituSpacing.md,
    this.sectionSpacing = 0,
    this.topPadding = RituSpacing.lg,
    this.bottomPadding = RituSpacing.lg,
    this.footerTop = 0,
    this.footerBottom,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
  });

  final AuroraScene aurora;
  final List<Widget> children;
  final Widget? center;
  final Widget? footer;
  final RituTab? tab;
  final double spacing;
  final double sectionSpacing;
  final double topPadding;
  final double bottomPadding;
  final double footerTop;
  final double? footerBottom;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final hasTab = tab != null;
    final content = Column(
      crossAxisAlignment: crossAxisAlignment,
      spacing: spacing,
      children: children,
    );

    late final Widget scrollBody;
    if (hasTab) {
      scrollBody = Padding(
        padding: EdgeInsets.fromLTRB(
          RituSpacing.pageMargin,
          topPadding,
          RituSpacing.pageMargin,
          RituSpacing.pageMargin + 88 + bottomInset,
        ),
        child: _FillScroll(child: content),
      );
    } else if (footer == null && center == null) {
      scrollBody = Padding(
        padding: EdgeInsets.fromLTRB(
          RituSpacing.pageMargin,
          topPadding,
          RituSpacing.pageMargin,
          bottomPadding,
        ),
        child: _FillScroll(child: content),
      );
    } else {
      scrollBody = Padding(
        padding: EdgeInsets.fromLTRB(
          RituSpacing.pageMargin,
          topPadding,
          RituSpacing.pageMargin,
          0,
        ),
        child: _FillScroll(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sectionSpacing,
            children: [
              content,
              ?center,
              if (footer != null)
                Padding(
                  padding: EdgeInsets.only(
                    top: footerTop,
                    bottom: footerBottom ?? bottomPadding,
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      );
    }

    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: context.ritu.surfaceContainerLowest,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
      backgroundColor: context.ritu.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(constraints.maxWidth, 448.0);
          return ColoredBox(
            color: context.ritu.surfaceContainer,
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: width,
                height: constraints.maxHeight,
                child: ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: context.ritu.surface),
                      AuroraBackground(scene: aurora),
                      Positioned.fill(
                        child: SafeArea(
                          top: true,
                          bottom: !hasTab,
                          child: scrollBody,
                        ),
                      ),
                      if (hasTab)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: AppBottomNav(current: tab!),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}

class _FillScroll extends StatelessWidget {
  const _FillScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const ClampingScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
  }
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current});

  final RituTab current;

  void _select(BuildContext context, RituTab next, String route) {
    if (next == current) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.ritu.surfaceContainerLowest,
        border: Border(top: BorderSide(color: context.ritu.surfaceVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: RituSpacing.md,
            vertical: RituSpacing.sm,
          ),
          child: SizedBox(
            height: 36,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _NavItem(
                    icon: Symbols.home,
                    label: 'Today',
                    active: current == RituTab.today,
                    onTap: () =>
                        _select(context, RituTab.today, RituRoutes.today),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Symbols.show_chart,
                    label: 'Curve',
                    active: current == RituTab.curve,
                    onTap: () =>
                        _select(context, RituTab.curve, RituRoutes.curve),
                  ),
                ),
                Expanded(
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      Positioned(
                        top: -22,
                        child: _CameraButton(
                          onTap: () =>
                              Navigator.of(context).pushNamed(RituRoutes.scan),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Symbols.spa,
                    label: 'Shelf',
                    active: current == RituTab.shelf,
                    onTap: () =>
                        _select(context, RituTab.shelf, RituRoutes.shelf),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Symbols.person,
                    label: 'Me',
                    active: current == RituTab.settings,
                    onTap: () =>
                        _select(context, RituTab.settings, RituRoutes.settings),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? context.ritu.primary : context.ritu.onSurfaceVariant;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: SizedBox(
        height: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RituIcon(icon, size: 16, color: color, fill: active ? 1 : 0),
            const SizedBox(height: RituSpacing.xs),
            Text(label, style: RituText.labelSm.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

class _CameraButton extends StatelessWidget {
  const _CameraButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Scan face',
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: context.ritu.primaryContainer,
            shape: BoxShape.circle,
            border: Border.all(
              color: context.ritu.surfaceContainerLowest,
              width: 4,
            ),
            boxShadow: RituShadows.md,
          ),
          alignment: Alignment.center,
          child: RituIcon(
            Symbols.photo_camera,
            size: 20,
            color: context.ritu.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}
