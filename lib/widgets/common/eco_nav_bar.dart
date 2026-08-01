import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/utils/motion.dart';

class _NavItemSpec {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavItemSpec(this.label, this.icon, this.activeIcon);
}

/// The bottom navigation bar: a full-width bar with a green pill that
/// glides behind the active tab. Active tab shows filled icon + label;
/// inactive tabs are outlined icon only. The last slot (Settings) is an
/// action that pushes over the shell and never renders as selected.
class EcoNavBar extends StatelessWidget {
  /// Index of the active shell branch (0–3). Settings (4) is never active.
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const EcoNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  static const List<_NavItemSpec> _items = [
    _NavItemSpec('Dashboard', Icons.dashboard_outlined, Icons.dashboard),
    _NavItemSpec('Daily Log', Icons.eco_outlined, Icons.eco),
    _NavItemSpec('Challenges', Icons.emoji_events_outlined, Icons.emoji_events),
    _NavItemSpec('Community', Icons.people_outline, Icons.people),
    _NavItemSpec('Settings', Icons.person_outline, Icons.person),
  ];

  static const double _pillHeight = 60;

  @override
  Widget build(BuildContext context) {
    final reduced = reducedMotion(context);
    // Deliberately under-inset (same 0.4 factor as the pre-redesign bar):
    // a full safe-area inset makes the bar feel needlessly tall on iPhones.
    final bottomInset = MediaQuery.of(context).viewPadding.bottom * 0.4;

    return Container(
      decoration: BoxDecoration(
        color: context.eco.background,
        border: Border(top: BorderSide(color: context.eco.outline)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: EcoTokens.navBarHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final slotWidth = constraints.maxWidth / _items.length;
              final pillWidth = slotWidth - EcoTokens.s8;

              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: reduced ? Duration.zero : EcoTokens.base,
                    curve: EcoTokens.enter,
                    left: slotWidth * selectedIndex +
                        (slotWidth - pillWidth) / 2,
                    top: (EcoTokens.navBarHeight - _pillHeight) / 2,
                    width: pillWidth,
                    height: _pillHeight,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: context.eco.glow.withValues(alpha: 0.12),
                        // Continuous (squircle-style) corners — reads as a
                        // soft rectangle, not a stadium pill.
                        shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(32),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (int i = 0; i < _items.length; i++)
                        Expanded(
                          child: _EcoNavItem(
                            spec: _items[i],
                            // Settings (index 4) is an action, never active.
                            isActive: i == selectedIndex && i < 4,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onTabSelected(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EcoNavItem extends StatefulWidget {
  final _NavItemSpec spec;
  final bool isActive;
  final VoidCallback onTap;

  const _EcoNavItem({
    required this.spec,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_EcoNavItem> createState() => _EcoNavItemState();
}

class _EcoNavItemState extends State<_EcoNavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduced = reducedMotion(context);
    final color = widget.isActive
        ? context.eco.accent
        : context.eco.textSecondary;

    return Semantics(
      button: true,
      selected: widget.isActive,
      label: widget.spec.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.9 : 1.0,
          duration: reduced ? Duration.zero : EcoTokens.pressIn,
          curve: Curves.easeOut,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: reduced ? Duration.zero : EcoTokens.pressOut,
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Icon(
                  widget.isActive ? widget.spec.activeIcon : widget.spec.icon,
                  key: ValueKey(widget.isActive),
                  color: color,
                  size: 24,
                ),
              ),
              // Labels stay visible on every tab so each destination is
              // always identifiable; the active one gets weight + accent.
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: reduced ? Duration.zero : EcoTokens.pressOut,
                    curve: Curves.easeOut,
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 11,
                      fontWeight: widget.isActive
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: color,
                    ),
                    child: Text(widget.spec.label, maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
