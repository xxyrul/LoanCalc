import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/expressive_theme.dart';

/// Lightweight bridge allowing each calculator tab to expose its contextual
/// WhatsApp Share and Copy actions to the detached floating action button.
class TabShareBridge {
  VoidCallback? onShareWhatsApp;
  VoidCallback? onCopy;
  String? copyLabel;
}

/// Option descriptor for [ExpressiveSegmentedPill].
class ExpressivePillOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  const ExpressivePillOption({
    required this.value,
    required this.label,
    this.icon,
  });
}

/// Material 3 Expressive full-pill segmented control with a spring-animated
/// sliding indicator capsule.
class ExpressiveSegmentedPill<T> extends StatelessWidget {
  final List<ExpressivePillOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;

  const ExpressiveSegmentedPill({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final selectedIndex = options.indexWhere((o) => o.value == selected);
    final safeIndex = selectedIndex < 0 ? 0 : selectedIndex;
    final count = options.length;
    final alignX = count <= 1 ? 0.0 : -1.0 + (2.0 * safeIndex / (count - 1));

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / count;
          return Stack(
            children: [
              AnimatedAlign(
                duration: ExpressiveMotion.medium,
                curve: ExpressiveMotion.spatialFast,
                alignment: Alignment(alignX, 0),
                child: Container(
                  width: slotWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
                  ),
                ),
              ),
              Row(
                children: options.map((opt) {
                  final isSelected = opt.value == selected;
                  final fg = isSelected ? cs.onPrimary : cs.onSurfaceVariant;
                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
                      onTap: () {
                        if (!isSelected) {
                          HapticFeedback.selectionClick();
                          onChanged(opt.value);
                        }
                      },
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (opt.icon != null) ...[
                                Icon(opt.icon, size: 17, color: fg),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(
                                  opt.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: fg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Material 3 Expressive tonal section card (`24dp` corners) with an optional
/// icon badge header and trailing badge widget.
class ExpressiveSectionCard extends StatelessWidget {
  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;

  const ExpressiveSectionCard({
    super.key,
    this.title,
    this.icon,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(ExpressiveRadii.card),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null || trailing != null) ...[
              Row(
                children: [
                  if (icon != null) ...[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        size: 18,
                        color: cs.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  if (title != null)
                    Expanded(
                      child: Text(
                        title!,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                  if (trailing != null) trailing!,
                ],
              ),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Material 3 Expressive Hero Result Card (`28dp` corners) for primary outputs.
class ExpressiveHeroCard extends StatelessWidget {
  final Color backgroundColor;
  final Color? borderColor;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const ExpressiveHeroCard({
    super.key,
    required this.backgroundColor,
    this.borderColor,
    required this.child,
    this.padding = const EdgeInsets.all(22),
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: ExpressiveMotion.medium,
      curve: ExpressiveMotion.effects,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(ExpressiveRadii.hero),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.5)
            : null,
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

/// Android 16/17 Material 3 Expressive grouped segmented list container where
/// top/bottom items have `22dp` outer corners and `6dp` inner corners.
class ExpressiveGroupedList extends StatelessWidget {
  final String? sectionTitle;
  final IconData? sectionIcon;
  final List<Widget> items;

  const ExpressiveGroupedList({
    super.key,
    this.sectionTitle,
    this.sectionIcon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sectionTitle != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 10),
            child: Row(
              children: [
                if (sectionIcon != null) ...[
                  Icon(sectionIcon, size: 16, color: cs.primary),
                  const SizedBox(width: 7),
                ],
                Text(
                  sectionTitle!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.1,
                    color: cs.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
        for (int i = 0; i < items.length; i++) ...[
          _buildItemContainer(cs, i, items.length, items[i]),
          if (i != items.length - 1) const SizedBox(height: 3),
        ],
      ],
    );
  }

  Widget _buildItemContainer(
    ColorScheme cs,
    int index,
    int total,
    Widget child,
  ) {
    final isFirst = index == 0;
    final isLast = index == total - 1;
    final topRadius = Radius.circular(
      isFirst ? ExpressiveRadii.groupedOuter : ExpressiveRadii.groupedInner,
    );
    final bottomRadius = Radius.circular(
      isLast ? ExpressiveRadii.groupedOuter : ExpressiveRadii.groupedInner,
    );

    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: topRadius, bottom: bottomRadius),
      child: Material(
        color: cs.surfaceContainerLow,
        child: child,
      ),
    );
  }
}

/// Pill-shaped stepper control (`- [value] +`) used for borrower age selectors.
class ExpressiveStepperPill extends StatelessWidget {
  final String label;
  final String valueText;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final VoidCallback? onValueTap;

  const ExpressiveStepperPill({
    super.key,
    required this.label,
    required this.valueText,
    this.onDecrement,
    this.onIncrement,
    this.onValueTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepperCircleBtn(
                icon: Icons.remove_rounded,
                onPressed: onDecrement,
              ),
              InkWell(
                borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
                onTap: onValueTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Text(
                    valueText,
                    style: ExpressiveTheme.tabular(
                      TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              _StepperCircleBtn(
                icon: Icons.add_rounded,
                onPressed: onIncrement,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepperCircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _StepperCircleBtn({required this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = onPressed != null;

    return Material(
      color: enabled ? cs.primaryContainer : cs.surfaceContainerHighest,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onPressed!();
              },
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 18,
            color: enabled
                ? cs.onPrimaryContainer
                : cs.onSurfaceVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

/// Reusable M3 Expressive pill CTA stack for WhatsApp sharing & clipboard copy.
class ExpressiveShareActionGroup extends StatelessWidget {
  final String whatsAppLabel;
  final String copyLabel;
  final VoidCallback onShareWhatsApp;
  final VoidCallback onCopy;

  const ExpressiveShareActionGroup({
    super.key,
    required this.whatsAppLabel,
    required this.copyLabel,
    required this.onShareWhatsApp,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: ExpressiveTheme.whatsAppGreen,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: const StadiumBorder(),
          ),
          onPressed: () {
            HapticFeedback.mediumImpact();
            onShareWhatsApp();
          },
          icon: const Icon(Icons.send_rounded, size: 20),
          label: Text(
            whatsAppLabel,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.15,
            ),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            backgroundColor: cs.secondaryContainer,
            foregroundColor: cs.onSecondaryContainer,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: const StadiumBorder(),
          ),
          onPressed: () {
            HapticFeedback.selectionClick();
            onCopy();
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: Text(
            copyLabel,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Small tonal pill value badge for sliders and card headers.
class ExpressiveValueBadge extends StatelessWidget {
  final String text;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const ExpressiveValueBadge({
    super.key,
    required this.text,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor ?? cs.primaryContainer,
        borderRadius: BorderRadius.circular(ExpressiveRadii.pill),
      ),
      child: Text(
        text,
        style: ExpressiveTheme.tabular(
          TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: foregroundColor ?? cs.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}
