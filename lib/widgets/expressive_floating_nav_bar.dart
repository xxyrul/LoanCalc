import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/expressive_theme.dart';

/// Standard scroll clearance to keep content above the floating pill dock.
const double kExpressiveFloatingBarClearance = 108.0;

class ExpressiveNavDestination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const ExpressiveNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

class ExpressiveFabMenuAction {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const ExpressiveFabMenuAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.backgroundColor,
    this.foregroundColor,
  });
}

/// Android 17 Google App-style floating frosted pill navigation bar paired with
/// a detached circular Material 3 Expressive expandable action button.
class ExpressiveFloatingNavBar extends StatefulWidget {
  final TabController tabController;
  final List<ExpressiveNavDestination> destinations;
  final List<ExpressiveFabMenuAction> fabActions;
  final String fabTooltip;

  const ExpressiveFloatingNavBar({
    super.key,
    required this.tabController,
    required this.destinations,
    required this.fabActions,
    required this.fabTooltip,
  });

  @override
  State<ExpressiveFloatingNavBar> createState() => _ExpressiveFloatingNavBarState();
}

class _ExpressiveFloatingNavBarState extends State<ExpressiveFloatingNavBar> {
  bool _menuOpen = false;

  @override
  void initState() {
    super.initState();
    widget.tabController.addListener(_handleTabChanged);
  }

  @override
  void didUpdateWidget(covariant ExpressiveFloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabController != widget.tabController) {
      oldWidget.tabController.removeListener(_handleTabChanged);
      widget.tabController.addListener(_handleTabChanged);
    }
  }

  @override
  void dispose() {
    widget.tabController.removeListener(_handleTabChanged);
    super.dispose();
  }

  void _handleTabChanged() {
    if (_menuOpen && mounted) {
      setState(() => _menuOpen = false);
    }
  }

  void _toggleMenu() {
    HapticFeedback.mediumImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _menuOpen = !_menuOpen);
  }

  void _closeMenu() {
    if (_menuOpen) {
      setState(() => _menuOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    final bottomInset = media.padding.bottom;
    final keyboardOpen = media.viewInsets.bottom > 0;

    if (keyboardOpen && _menuOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _menuOpen) {
          setState(() => _menuOpen = false);
        }
      });
    }

    final dockBottomOffset = bottomInset + 14.0;
    final scrimBaseColor = theme.scaffoldBackgroundColor;

    return Stack(
      children: [
        // 1. Subtle edge-to-edge bottom fade scrim behind the floating dock
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: dockBottomOffset + 84,
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: ExpressiveMotion.fast,
              opacity: keyboardOpen ? 0.0 : 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      scrimBaseColor.withValues(alpha: 0.0),
                      scrimBaseColor.withValues(alpha: 0.72),
                      scrimBaseColor.withValues(alpha: 0.94),
                    ],
                    stops: const [0.0, 0.58, 1.0],
                  ),
                ),
              ),
            ),
          ),
        ),

        // 2. Dim backdrop when the detached Expressive FAB menu is expanded
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_menuOpen,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeMenu,
              child: AnimatedContainer(
                duration: ExpressiveMotion.fast,
                curve: ExpressiveMotion.effects,
                color: _menuOpen
                    ? Colors.black.withValues(alpha: isDark ? 0.45 : 0.22)
                    : Colors.transparent,
              ),
            ),
          ),
        ),

        // 3. Expanded Expressive FAB menu pills above the detached action button
        Positioned(
          right: 16,
          bottom: dockBottomOffset + 74,
          child: IgnorePointer(
            ignoring: !_menuOpen || keyboardOpen,
            child: AnimatedOpacity(
              duration: ExpressiveMotion.fast,
              curve: ExpressiveMotion.effects,
              opacity: _menuOpen && !keyboardOpen ? 1.0 : 0.0,
              child: AnimatedSlide(
                duration: ExpressiveMotion.medium,
                curve: ExpressiveMotion.spatialFast,
                offset: _menuOpen ? Offset.zero : const Offset(0, 0.25),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < widget.fabActions.length; i++) ...[
                      _ExpressiveMenuPill(
                        action: widget.fabActions[i],
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          final callback = widget.fabActions[i].onTap;
                          _closeMenu();
                          callback();
                        },
                      ),
                      if (i != widget.fabActions.length - 1)
                        const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),

        // 4. Floating Pill Navigation Dock + Detached Circular Action FAB
        Positioned(
          left: 16,
          right: 16,
          bottom: dockBottomOffset,
          child: IgnorePointer(
            ignoring: keyboardOpen,
            child: AnimatedSlide(
              duration: ExpressiveMotion.medium,
              curve: ExpressiveMotion.spatialDefault,
              offset: keyboardOpen ? const Offset(0, 1.4) : Offset.zero,
              child: AnimatedOpacity(
                duration: ExpressiveMotion.fast,
                curve: ExpressiveMotion.effects,
                opacity: keyboardOpen ? 0.0 : 1.0,
                child: Row(
                  children: [
                    // Frosted Floating Pill Navigation Container
                    Expanded(
                      child: _FloatingNavPill(
                        tabController: widget.tabController,
                        destinations: widget.destinations,
                        onSelect: (index) {
                          HapticFeedback.selectionClick();
                          FocusManager.instance.primaryFocus?.unfocus();
                          _closeMenu();
                          widget.tabController.animateTo(
                            index,
                            duration: ExpressiveMotion.medium,
                            curve: ExpressiveMotion.spatialDefault,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Detached Companion Circular Expressive Action FAB
                    _DetachedActionFab(
                      isOpen: _menuOpen,
                      tooltip: widget.fabTooltip,
                      onTap: _toggleMenu,
                      colorScheme: cs,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FloatingNavPill extends StatelessWidget {
  final TabController tabController;
  final List<ExpressiveNavDestination> destinations;
  final ValueChanged<int> onSelect;

  const _FloatingNavPill({
    required this.tabController,
    required this.destinations,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final anim = tabController.animation ?? kAlwaysDismissedAnimation;

    return Container(
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh.withValues(
                alpha: isDark ? 0.86 : 0.90,
              ),
              borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
              border: Border.all(
                color: cs.outlineVariant.withValues(
                  alpha: isDark ? 0.42 : 0.65,
                ),
                width: 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: AnimatedBuilder(
                animation: anim,
                builder: (context, _) {
                  final count = destinations.length;
                  final currentValue =
                      (tabController.animation?.value ??
                              tabController.index.toDouble())
                          .clamp(0.0, (count - 1).toDouble());

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final itemWidth = constraints.maxWidth / count;
                      final indicatorLeft = currentValue * itemWidth;

                      return Stack(
                        children: [
                          // Sliding active capsule indicator
                          Positioned(
                            left: indicatorLeft,
                            top: 0,
                            bottom: 0,
                            width: itemWidth,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: cs.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  ExpressiveRadii.pill,
                                ),
                              ),
                            ),
                          ),
                          // Destination buttons
                          Row(
                            children: List.generate(count, (index) {
                              final dest = destinations[index];
                              final proximity = (1.0 - (currentValue - index).abs())
                                  .clamp(0.0, 1.0);
                              final isSelected = proximity > 0.5;
                              final fgColor = Color.lerp(
                                cs.onSurfaceVariant,
                                cs.onPrimaryContainer,
                                proximity,
                              )!;

                              return Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: isSelected,
                                  label: dest.label,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      ExpressiveRadii.pill,
                                    ),
                                    splashColor: cs.primary.withValues(alpha: 0.10),
                                    highlightColor: Colors.transparent,
                                    onTap: () => onSelect(index),
                                    child: Center(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Transform.scale(
                                              scale: 0.94 + (0.10 * proximity),
                                              child: Icon(
                                                isSelected
                                                    ? dest.selectedIcon
                                                    : dest.icon,
                                                size: 21,
                                                color: fgColor,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              dest.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                height: 1.1,
                                                letterSpacing: 0.1,
                                                fontWeight: isSelected
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                                color: fgColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetachedActionFab extends StatelessWidget {
  final bool isOpen;
  final String tooltip;
  final VoidCallback onTap;
  final ColorScheme colorScheme;
  final bool isDark;

  const _DetachedActionFab({
    required this.isOpen,
    required this.tooltip,
    required this.onTap,
    required this.colorScheme,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isOpen ? colorScheme.primaryContainer : colorScheme.primary;
    final fgColor = isOpen
        ? colorScheme.onPrimaryContainer
        : colorScheme.onPrimary;
    final borderRadius = BorderRadius.circular(isOpen ? 20 : 32);

    return Tooltip(
      message: tooltip,
      child: AnimatedContainer(
        duration: ExpressiveMotion.medium,
        curve: ExpressiveMotion.spatialFast,
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: borderRadius,
          boxShadow: [
            BoxShadow(
              color: colorScheme.primary.withValues(
                alpha: isDark ? 0.36 : 0.28,
              ),
              blurRadius: isOpen ? 16 : 20,
              offset: const Offset(0, 6),
              spreadRadius: -2,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: onTap,
            child: Center(
              child: AnimatedRotation(
                duration: ExpressiveMotion.medium,
                curve: ExpressiveMotion.spatialFast,
                turns: isOpen ? 0.25 : 0.0,
                child: AnimatedSwitcher(
                  duration: ExpressiveMotion.fast,
                  child: Icon(
                    isOpen ? Icons.close_rounded : Icons.share_rounded,
                    key: ValueKey<bool>(isOpen),
                    color: fgColor,
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpressiveMenuPill extends StatelessWidget {
  final ExpressiveFabMenuAction action;
  final VoidCallback onPressed;

  const _ExpressiveMenuPill({
    required this.action,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = action.backgroundColor ?? cs.secondaryContainer;
    final fg = action.foregroundColor ?? cs.onSecondaryContainer;

    return Material(
      color: bg,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.26),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(action.icon, color: fg, size: 20),
              const SizedBox(width: 10),
              Text(
                action.label,
                style: TextStyle(
                  color: fg,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
