import 'package:appwrite/appwrite.dart';

import '../config/appwrite_config.dart';

class AppwriteBackend {
  AppwriteBackend._();

  static final Client client = Client()
    ..setEndpoint(AppwriteConfig.endpoint)
    ..setProject(AppwriteConfig.projectId);

  static final Account account = Account(client);
  static final TablesDB tables = TablesDB(client);
  static final Storage storage = Storage(client);

  /// Tests and offline demos can disable remote writes while keeping the
  /// local cache fully functional.
  static bool remoteDisabled = false;

  static bool get tripsConfigured =>
      !remoteDisabled &&
      AppwriteConfig.databaseId.isNotEmpty &&
      AppwriteConfig.tripsTableId.isNotEmpty;
}
