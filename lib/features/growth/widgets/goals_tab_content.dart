import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';

class GoalsTabContent extends ConsumerStatefulWidget {
  const GoalsTabContent({super.key});

  @override
  ConsumerState<GoalsTabContent> createState() => _GoalsTabContentState();
}

class _GoalsTabContentState extends ConsumerState<GoalsTabContent> {
  final _monthlyCtrl = TextEditingController();
  final _weeklyCtrl = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _monthlyCtrl.dispose();
    _weeklyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(growthGoalsProvider);

    return goals.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: KhidmahColors.primary),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (g) {
        if (!_loaded) {
          _monthlyCtrl.text = '${g.monthlyHoursGoal}';
          _weeklyCtrl.text = '${g.weeklyShiftsGoal}';
          _loaded = true;
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StreakBox(
                    label: 'Current Streak',
                    value: '${g.currentStreak}',
                    icon: Icons.local_fire_department_outlined,
                    color: KhidmahColors.amber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StreakBox(
                    label: 'Best Streak',
                    value: '${g.longestStreak}',
                    icon: Icons.emoji_events_outlined,
                    color: KhidmahColors.gold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _GoalProgress(
              title: 'Monthly Hours',
              current: g.monthlyHoursProgress.toStringAsFixed(1),
              goal: g.monthlyHoursGoal.toString(),
              unit: 'h',
              progress: g.monthlyHoursGoal > 0
                  ? (g.monthlyHoursProgress / g.monthlyHoursGoal).clamp(0.0, 1.0)
                  : 0,
              color: KhidmahColors.primary,
            ),
            const SizedBox(height: 12),
            _GoalProgress(
              title: 'Weekly Shifts',
              current: g.weeklyShiftsProgress.toString(),
              goal: g.weeklyShiftsGoal.toString(),
              unit: ' shifts',
              progress: g.weeklyShiftsGoal > 0
                  ? (g.weeklyShiftsProgress / g.weeklyShiftsGoal)
                      .clamp(0.0, 1.0)
                  : 0,
              color: KhidmahColors.emerald,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _monthlyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Monthly hours goal',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _weeklyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Weekly shifts goal',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final monthly =
                    int.tryParse(_monthlyCtrl.text) ?? g.monthlyHoursGoal;
                final weekly =
                    int.tryParse(_weeklyCtrl.text) ?? g.weeklyShiftsGoal;
                await ref.read(growthRepositoryProvider).saveGoals(
                      volunteerProfileId: g.volunteerProfileId,
                      monthlyHours: monthly,
                      weeklyShifts: weekly,
                    );
                ref.invalidate(growthGoalsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Goals saved')),
                  );
                }
              },
              child: const Text('Save goals'),
            ),
          ],
        );
      },
    );
  }
}

class _StreakBox extends StatelessWidget {
  const _StreakBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KhidmahColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: KhidmahTypography.label()),
        ],
      ),
    );
  }
}

class _GoalProgress extends StatelessWidget {
  const _GoalProgress({
    required this.title,
    required this.current,
    required this.goal,
    required this.unit,
    required this.progress,
    required this.color,
  });

  final String title;
  final String current;
  final String goal;
  final String unit;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KhidmahColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: KhidmahTypography.title()),
              Text(
                '$current / $goal$unit',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: KhidmahColors.cardBorder,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(progress * 100).toStringAsFixed(0)}% complete',
            style: KhidmahTypography.label(),
          ),
        ],
      ),
    );
  }
}
