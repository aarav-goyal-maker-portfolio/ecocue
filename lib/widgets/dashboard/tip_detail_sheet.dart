import 'package:flutter/material.dart';

import 'package:ecohealth/constants/eco_tokens.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/ai_tips_service.dart';
import 'package:ecohealth/widgets/common/app_snack_bar.dart';
import 'package:ecohealth/widgets/common/icon_tile.dart';

/// Everything a tip needs to render its detail sheet. A param object so the
/// later personalization phase can add fields (impact, "why this tip")
/// without touching call sites.
class TipDetail {
  final String category;
  final String text;
  final String tipId;
  final Color color;
  final IconData icon;

  /// Future personalization hook ("Transport is 60% of your footprint").
  final String? whyThisTip;

  /// Whether the server already has this tip set marked read — keeps the
  /// "Mark as done" state across sheet reopens and app restarts.
  final bool initiallyDone;

  const TipDetail({
    required this.category,
    required this.text,
    required this.tipId,
    required this.color,
    required this.icon,
    this.whyThisTip,
    this.initiallyDone = false,
  });
}

Future<void> showTipDetailSheet(
  BuildContext context,
  TipDetail tip, {
  VoidCallback? onMarkedDone,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (context) => TipDetailSheet(tip: tip, onMarkedDone: onMarkedDone),
  );
}

/// Bottom sheet with the full tip and a "Mark as done" action wiring the
/// (previously unused) read endpoint — the first engagement signal tips
/// personalization can learn from.
class TipDetailSheet extends StatefulWidget {
  final TipDetail tip;
  final VoidCallback? onMarkedDone;

  const TipDetailSheet({super.key, required this.tip, this.onMarkedDone});

  @override
  State<TipDetailSheet> createState() => _TipDetailSheetState();
}

class _TipDetailSheetState extends State<TipDetailSheet> {
  late bool _done = widget.tip.initiallyDone;
  bool _saving = false;

  Future<void> _markDone() async {
    if (_done || _saving) return;
    setState(() {
      _done = true;
      _saving = true;
    });
    final ok = await AiTipsService.markTipRead(widget.tip.tipId);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      widget.onMarkedDone?.call();
    } else {
      setState(() => _done = false);
      AppSnackBar.error(context, "Couldn't save — try again");
    }
  }

  @override
  Widget build(BuildContext context) {
    final tip = widget.tip;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: EcoTokens.s20,
          right: EcoTokens.s20,
          top: EcoTokens.s12,
          bottom: EcoTokens.s20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: context.eco.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: EcoTokens.s20),
            Row(
              children: [
                IconTile(icon: tip.icon, color: tip.color),
                const SizedBox(width: EcoTokens.s12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: EcoTokens.s12, vertical: 6),
                  decoration: BoxDecoration(
                    color: tip.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tip.category.toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: tip.color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EcoTokens.s16),
            Text(
              tip.text,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 16,
                height: 1.55,
                color: context.eco.textBody,
              ),
            ),
            if (tip.whyThisTip != null) ...[
              const SizedBox(height: EcoTokens.s12),
              Container(
                padding: const EdgeInsets.all(EcoTokens.s12),
                decoration: BoxDecoration(
                  color: context.eco.surfaceAlt.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(EcoTokens.rChip),
                ),
                child: Row(
                  children: [
                    Icon(Icons.insights_rounded,
                        size: 16, color: context.eco.accent),
                    const SizedBox(width: EcoTokens.s8),
                    Expanded(
                      child: Text(
                        tip.whyThisTip!,
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 12.5,
                          color: context.eco.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: EcoTokens.s24),
            Semantics(
              button: true,
              label: _done ? 'Marked as done' : 'Mark this tip as done',
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: _done ? null : _markDone,
                  style: FilledButton.styleFrom(
                    backgroundColor: context.eco.accent,
                    foregroundColor: context.eco.onAccent,
                    disabledBackgroundColor:
                        context.eco.success.withValues(alpha: 0.2),
                    disabledForegroundColor: context.eco.success,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(EcoTokens.rChip),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  icon: Icon(
                    _done
                        ? Icons.check_circle_rounded
                        : Icons.task_alt_rounded,
                    size: 20,
                  ),
                  label: Text(_done ? 'Done today' : 'Mark as done'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
