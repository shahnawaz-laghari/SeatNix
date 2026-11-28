import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seatnix/screens/notifications_screen.dart';
import 'package:seatnix/services/auth_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppwriteAuthService.cachedUser = null;
  });

  testWidgets('user can select all app notices and delete them', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: NotificationsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to SeatNix'), findsOneWidget);
    expect(find.text('Your tickets are easy to find'), findsOneWidget);

    await tester.tap(find.byTooltip('Select notifications'));
    await tester.pump();
    await tester.tap(find.byTooltip('Select all'));
    await tester.pump();

    expect(find.byType(Checkbox), findsNWidgets(2));

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to SeatNix'), findsNothing);
    expect(find.text('Your tickets are easy to find'), findsNothing);
    expect(find.textContaining('notifications deleted'), findsOneWidget);
  });
}
