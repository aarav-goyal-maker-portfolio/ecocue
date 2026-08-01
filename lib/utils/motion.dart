import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'package:ecohealth/constants/eco_tokens.dart';

/// The one reduce-motion check every animated widget consults. Covers the
/// OS "Reduce Motion"/"Remove animations" settings and Android battery
/// saver, which set the same flag.
bool reducedMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

extension StaggerIn on Widget {
  /// Section entrance reveal (fade + small upward slide), staggered by
  /// [slot]. Under reduced motion — or once the intro has played and
  /// [play] is false — the child renders untouched.
  Widget staggerIn(BuildContext context, int slot, {bool play = true}) {
    if (!play || reducedMotion(context)) return this;
    final delay = Duration(milliseconds: 80 * slot);
    return animate()
        .fadeIn(delay: delay, duration: EcoTokens.entrance, curve: EcoTokens.enter)
        .slideY(
          begin: 0.06,
          delay: delay,
          duration: EcoTokens.entrance,
          curve: EcoTokens.enter,
        );
  }
}
