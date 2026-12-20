import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khidmah/features/shell/volunteer_bottom_nav.dart';

void main() {
  testWidgets('bottom nav uses More instead of Profile', (tester) async {
    var tapped = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: VolunteerBottomNav(
            currentIndex: 0,
            onTap: (i) => tapped = i,
          ),
        ),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Schedule'), findsOneWidget);
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    expect(find.text('Profile'), findsNothing);

    await tester.tap(find.text('More'));
    expect(tapped, 4);
  });

  testWidgets('More badge stays a compact count, not a full tab fill', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: VolunteerBottomNav(
            currentIndex: 0,
            moreBadge: 3,
            onTap: (_) {},
          ),
        ),
      ),
    );

    final badge = tester.getSize(find.text('3'));
    expect(badge.width, lessThan(24));
    expect(find.byIcon(Icons.grid_view_outlined), findsOneWidget);
  });
}
