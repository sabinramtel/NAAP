import 'package:flutter/material.dart';

import '../app_flow.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../services/profile_store.dart';
import '../widgets/primary_button.dart';

/// US-012: height screen during setup or editing from Profile.
class HeightScreen extends StatefulWidget {
  final bool editing;
  const HeightScreen({super.key, this.editing = false});

  @override
  State<HeightScreen> createState() => _HeightScreenState();
}

class _HeightScreenState extends State<HeightScreen> {
  final controller = TextEditingController(text: '170');
  String? error;
  bool saving = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final val = int.tryParse(controller.text.trim());
    if (val == null || val < 100 || val > 230) {
      setState(() => error = AppStrings.heightOutOfRange);
      return;
    }
    setState(() => saving = true);
    await ProfileStore.instance.updateCurrent((p) => p.copyWith(heightCm: val));
    if (!mounted) return;
    if (widget.editing) {
      Navigator.of(context).pop(true);
    } else {
      AppFlow.next(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.howTall)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.heightHelp, style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: AppStrings.centimetres,
                  errorText: error,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const Spacer(),
              PrimaryButton(label: AppStrings.continueText, loading: saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
