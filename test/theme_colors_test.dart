import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seatnix/widgets/auth_style.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'screen and card surfaces match in ${dark ? 'dark' : 'light'}',
      (tester) async {
        late BuildContext captured;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
            home: Builder(
              builder: (context) {
                captured = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        expect(screenBackground(captured), cardBackground(captured));
        expect(
          screenBackground(captured),
          dark ? const Color(0xFF121416) : Colors.white,
        );
      },
    );
  }
}
