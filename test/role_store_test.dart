import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seatnix/services/auth_service.dart';
import 'package:seatnix/services/role_store.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('passenger is the default role', () async {
    await roleController.load();
    expect(roleController.value, AccountRole.passenger);
  });

  test('driver role and bus details persist', () async {
    final controller = RoleController();
    await controller.save(
      AccountRole.driver,
      licenseNumber: 'DL-123',
      plateNumber: 'GK-4567',
      busModel: 'Volvo 9700',
    );

    final restored = RoleController();
    await restored.load();

    expect(restored.value, AccountRole.driver);
    expect(restored.licenseNumber, 'DL-123');
    expect(restored.plateNumber, 'GK-4567');
    expect(restored.busModel, 'Volvo 9700');
  });
}
