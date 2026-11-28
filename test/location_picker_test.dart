import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seatnix/widgets/location_picker.dart';

class _PickerHarness extends StatefulWidget {
  const _PickerHarness();

  @override
  State<_PickerHarness> createState() => _PickerHarnessState();
}

class _PickerHarnessState extends State<_PickerHarness> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: () async {
              final result = await showLocationPicker(
                context: context,
                title: 'Boarding from',
                selected: 'FET',
              );
              if (!mounted) return;
              setState(() => _picked = result);
            },
            child: const Text('Open picker'),
          ),
          Text('Picked: ${_picked ?? 'none'}'),
        ],
      ),
    );
  }
}

void main() {
  testWidgets('city picker searches and returns the selected city', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: _PickerHarness())),
    );

    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a city in Sindh'), findsOneWidget);
    expect(find.byType(ListTile), findsAtLeastNWidgets(3));

    await tester.enterText(find.byType(TextField), 'suk');
    await tester.pumpAndSettle();

    expect(find.text('Sukkur'), findsOneWidget);
    expect(find.text('Karachi'), findsNothing);

    await tester.tap(find.text('Sukkur'));
    await tester.pumpAndSettle();

    expect(find.text('Picked: Sukkur'), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('search field follows ${dark ? 'dark' : 'light'} theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
          ),
          home: const Scaffold(body: _PickerHarness()),
        ),
      );
      await tester.tap(find.text('Open picker'));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(
        field.decoration!.fillColor,
        dark ? const Color(0xFF1E2326) : const Color(0xFFF5F7F6),
      );
    });
  }

  testWidgets('city picker shows an empty state for unknown cities', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: _PickerHarness())),
    );

    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Lahore');
    await tester.pumpAndSettle();

    expect(find.text('No cities found'), findsOneWidget);
  });
}
