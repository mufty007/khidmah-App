import 'package:flutter_test/flutter_test.dart';
import 'package:khidmah/core/router/notification_links.dart';

void main() {
  test('training reminder opens the assigned module', () {
    expect(
      volunteerRouteFromNotificationLink(
        '/volunteer/growth/training/6c5f268a-36bc-447b-b8a6-2e8ab5fb9752',
      ),
      '/profile/training/6c5f268a-36bc-447b-b8a6-2e8ab5fb9752',
    );
  });

  test('training list link opens training, not growth', () {
    expect(
      volunteerRouteFromNotificationLink('/volunteer/growth/training'),
      '/profile/training',
    );
  });

  test('growth rewards link still opens rewards', () {
    expect(
      volunteerRouteFromNotificationLink('/volunteer/growth/rewards'),
      '/profile/growth?tab=rewards',
    );
  });
}
