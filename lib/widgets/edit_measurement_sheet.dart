import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../utils/measurement_info.dart';

/// US-040: bottom sheet to correct one measurement by hand.
///
///  AC1  Opens with the current value already filled in.
///  AC2  Save returns the new value; the caller shows it marked "Edited".
///  AC3  A value outside the realistic range shows a message and is not saved.
///
/// Returns the new value in cm, or null if the user cancelled.
Future<double?> showEditMeasurementSheet(
  BuildContext context, {
  required String measurementKey,
  required double currentCm,
  required bool nepali,
}) {
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true, // lets the sheet rise above the keyboard
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _EditSheet(
      info: MeasurementInfo.byKey(measurementKey),
      currentCm: currentCm,
      nepali: nepali,
    ),
  );
}

class _EditSheet extends StatefulWidget {
  final MeasurementInfo info;
  final double currentCm;
  final bool nepali;

  const _EditSheet({required this.info, required this.currentCm, required this.nepali});

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    // AC1: current value filled in.
    _controller = TextEditingController(text: widget.currentCm.toStringAsFixed(1));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final ne = widget.nepali;
    final value = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    if (value == null) {
      setState(() => _error = MeasureText.enterNumber(ne));
      return;
    }
    // AC3: outside a realistic range -> message, nothing saved.
    if (!widget.info.isRealistic(value)) {
      setState(() => _error = MeasureText.outOfRange(ne, widget.info.minCm, widget.info.maxCm));
      return;
    }
    // Keep one decimal place, same as the list shows.
    Navigator.of(context).pop((value * 10).roundToDouble() / 10);
  }

  @override
  Widget build(BuildContext context) {
    final ne = widget.nepali;
    return Padding(
      // Moves the sheet up when the keyboard opens.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                MeasureText.editTitle(ne, widget.info.label(ne)),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: MeasureText.valueCm(ne),
                  errorText: _error,
                  errorMaxLines: 3,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(MeasureText.cancel(ne)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(MeasureText.save(ne)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
