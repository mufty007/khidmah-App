import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/features/home/widgets/volunteer_check_in_pass.dart';

class VolunteerQrPage extends ConsumerWidget {
  const VolunteerQrPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(volunteerIdentityProvider);
    final dashboard = ref.watch(dashboardProvider);

    final userName = identity.value?.fullName ??
        dashboard.valueOrNull?.userName ??
        '';
    final volunteerProfileId = identity.value?.volunteerProfileId ??
        dashboard.valueOrNull?.volunteerProfileId;
    final upcomingShift = dashboard.valueOrNull?.upcomingShifts.isNotEmpty == true
        ? dashboard.valueOrNull!.upcomingShifts.first
        : null;

    return VolunteerCheckInPass(
      userName: userName,
      volunteerProfileId: volunteerProfileId,
      upcomingShift: upcomingShift,
      onClose: () =>
          context.canPop() ? context.pop() : context.go('/home'),
    );
  }
}
