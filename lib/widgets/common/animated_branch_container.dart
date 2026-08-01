import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/utils/motion.dart';

/// Container for StatefulShellRoute branch navigators: keeps every visited
/// branch mounted (state retention) while cross-fading + subtly scaling
/// between them on tab switch. Inactive branches are non-interactive and
/// their tickers pause. Instant swap under reduced motion.
class AnimatedBranchContainer extends StatelessWidget {
  final int currentIndex;
  final List<Widget> children;

  const AnimatedBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final reduced = reducedMotion(context);
    final duration = reduced ? Duration.zero : EcoTokens.base;

    return Stack(
      children: [
        for (int i = 0; i < children.length; i++)
          AnimatedOpacity(
            opacity: i == currentIndex ? 1.0 : 0.0,
            duration: duration,
            curve: EcoTokens.enter,
            child: AnimatedScale(
              scale: i == currentIndex ? 1.0 : 0.98,
              duration: duration,
              curve: EcoTokens.enter,
              child: IgnorePointer(
                ignoring: i != currentIndex,
                child: TickerMode(
                  enabled: i == currentIndex,
                  child: children[i],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
