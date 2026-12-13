import 'package:flutter/material.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';

/// Collects gender and/or date of birth when required for signup.
Future<({String? gender, String? dateOfBirth})?> showEligibilityDialog(
  BuildContext context, {
  required bool needsGender,
  required bool needsAge,
}) async {
  String? gender;
  DateTime? dob;

  return showDialog<({String? gender, String? dateOfBirth})>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Complete your profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'This opportunity needs a bit more info before you can sign up.',
              style: KhidmahTypography.body(),
            ),
            if (needsGender) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                borderRadius: BorderRadius.circular(16),
                dropdownColor: Colors.white,
                decoration: const InputDecoration(labelText: 'Gender'),
                items: const [
                  DropdownMenuItem(value: 'male', child: Text('Male')),
                  DropdownMenuItem(value: 'female', child: Text('Female')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (v) => setState(() => gender = v),
              ),
            ],
            if (needsAge) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime(2000),
                    firstDate: DateTime(1920),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => dob = picked);
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  dob == null
                      ? 'Select date of birth'
                      : '${dob!.month}/${dob!.day}/${dob!.year}',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (needsGender && gender == null) return;
              if (needsAge && dob == null) return;
              Navigator.pop(ctx, (
                gender: gender,
                dateOfBirth: dob?.toIso8601String().substring(0, 10),
              ));
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    ),
  );
}
