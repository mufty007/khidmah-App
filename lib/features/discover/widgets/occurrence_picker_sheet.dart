import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';
import 'package:khidmah/data/models/opportunity_models.dart';

class OccurrencePickerSheet extends StatefulWidget {
  const OccurrencePickerSheet({
    super.key,
    required this.opportunity,
    required this.dates,
    required this.signupCountsByDate,
    required this.mySignedDateKeys,
    required this.onConfirm,
  });

  final OpportunityItem opportunity;
  final List<DateTime> dates;
  final Map<String, int> signupCountsByDate;
  final Set<String> mySignedDateKeys;
  final ValueChanged<List<DateTime>> onConfirm;

  @override
  State<OccurrencePickerSheet> createState() => _OccurrencePickerSheetState();
}

class _OccurrencePickerSheetState extends State<OccurrencePickerSheet> {
  final _selected = <String>{};

  String _dateKey(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).toIso8601String().substring(0, 10);

  @override
  Widget build(BuildContext context) {
    final needed = widget.opportunity.volunteersNeeded ?? 0;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Select shifts', style: KhidmahTypography.display()),
                const SizedBox(height: 4),
                Text(
                  'Choose the dates you are available for this recurring opportunity.',
                  style: KhidmahTypography.subtitle(),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: widget.dates.length,
              itemBuilder: (_, i) {
                final d = widget.dates[i];
                final key = _dateKey(d);
                final count = widget.signupCountsByDate[key] ?? 0;
                final isFull = needed > 0 && count >= needed;
                final alreadySigned = widget.mySignedDateKeys.contains(key);
                final disabled = isFull || alreadySigned;
                final selected = _selected.contains(key);

                return CheckboxListTile(
                  value: selected,
                  onChanged: disabled
                      ? null
                      : (v) {
                          setState(() {
                            if (v == true) {
                              _selected.add(key);
                            } else {
                              _selected.remove(key);
                            }
                          });
                        },
                  title: Text(DateFormat('EEE, MMM d, y').format(d)),
                  subtitle: Text(
                    alreadySigned
                        ? 'Already signed up'
                        : isFull
                            ? 'Full'
                            : needed > 0
                                ? '${needed - count} spots left'
                                : 'Available',
                    style: KhidmahTypography.subtitle(
                      color: disabled ? KhidmahColors.muted : null,
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: _selected.isEmpty
                  ? null
                  : () {
                      final picked = widget.dates
                          .where((d) => _selected.contains(_dateKey(d)))
                          .toList();
                      widget.onConfirm(picked);
                    },
              child: Text(
                _selected.isEmpty
                    ? 'Select at least one date'
                    : 'Sign up (${_selected.length})',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<List<DateTime>?> showOccurrencePicker({
  required BuildContext context,
  required OpportunityItem opportunity,
  required List<DateTime> dates,
  required Map<String, int> signupCountsByDate,
  required Set<String> mySignedDateKeys,
}) {
  return showModalBottomSheet<List<DateTime>>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (_, __) => OccurrencePickerSheet(
        opportunity: opportunity,
        dates: dates,
        signupCountsByDate: signupCountsByDate,
        mySignedDateKeys: mySignedDateKeys,
        onConfirm: (picked) => Navigator.pop(ctx, picked),
      ),
    ),
  );
}
