import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seatnix/services/language.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('tr returns English text unchanged by default', () {
    languageController.value = languageEnglish;
    expect(tr('Continue'), 'Continue');
    expect(isUrdu, isFalse);
  });

  test('tr translates and substitutes placeholders in Urdu', () {
    languageController.value = languageUrdu;
    expect(tr('Continue'), 'جاری رکھیں');
    expect(tr('Hello, {name}', {'name': 'Derwesh'}), 'خوش آمدید، Derwesh');
  });

  test('unknown keys pass through with placeholders replaced', () {
    languageController.value = languageUrdu;
    expect(tr('Seat {number}', {'number': '3'}), 'Seat 3');
  });

  test('language choice persists across controller instances', () async {
    final controller = LanguageController();
    await controller.setLanguage(languageUrdu);

    final restored = LanguageController();
    await restored.load();

    expect(restored.value, languageUrdu);
  });
}
