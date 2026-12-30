import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../models/order.dart';
import '../../services/order_store.dart';

/// US-090: asks for a return with a reason (AC1). "Didn't fit" also asks
/// whether it was too small or too big (AC2), so the shop learns which way
/// its sizes run. Returns the changed order, or null when closed.
Future<ShopOrder?> showReturnSheet(BuildContext context, ShopOrder order) {
  return showModalBottomSheet<ShopOrder>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReturnSheet(order: order),
  );
}

class _ReturnSheet extends StatefulWidget {
  final ShopOrder order;

  const _ReturnSheet({required this.order});

  @override
  State<_ReturnSheet> createState() => _ReturnSheetState();
}

class _ReturnSheetState extends State<_ReturnSheet> {
  static const reasons = ['didntFit', 'notAsDescribed', 'damaged', 'changedMind'];

  String? reason;
  String? fitIssue; // 'small' or 'big'

  bool get ready => reason != null && (reason != 'didntFit' || fitIssue != null);

  void _send() {
    final r = reason;
    if (r == null) return;
    final changed = OrderStore.instance.requestReturn(widget.order, reason: r, fitIssue: r == 'didntFit' ? fitIssue : null);
    Navigator.of(context).pop(changed);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.returnItem, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
            const SizedBox(height: 4),
            Text(AppStrings.returnWhy, style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            // AC1: one reason. Plain tiles with a radio icon, read out as
            // selected or not by screen readers.
            for (final r in reasons)
              Semantics(
                selected: reason == r,
                button: true,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    reason == r ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: reason == r ? AppColors.blue : AppColors.textSecondary,
                  ),
                  title: Text(AppStrings.returnReasonName(r)),
                  onTap: () => setState(() {
                    reason = r;
                    if (r != 'didntFit') fitIssue = null;
                  }),
                ),
              ),
            // AC2: too small or too big.
            if (reason == 'didntFit') ...[
              Text(AppStrings.howDidItFit, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                emptySelectionAllowed: true,
                segments: [
                  ButtonSegment(value: 'small', label: Text(AppStrings.tooSmall)),
                  ButtonSegment(value: 'big', label: Text(AppStrings.tooBig)),
                ],
                selected: {if (fitIssue != null) fitIssue!},
                onSelectionChanged: (s) => setState(() => fitIssue = s.isEmpty ? null : s.first),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: ready ? _send : null, child: Text(AppStrings.sendReturn)),
            ),
          ],
        ),
      ),
    );
  }
}