import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../../models/category_model.dart';
import '../../models/friend_model.dart';
import '../../models/goal_model.dart';
import '../../models/transaction_model.dart';
import '../../models/user_settings_model.dart';

/// Owns the single Isar instance for the app. Opened once at startup and shared
/// via dependency injection.
class IsarService {
  Isar? _isar;

  Isar get instance {
    final isar = _isar;
    if (isar == null) {
      throw StateError('IsarService.open() must be awaited before use.');
    }
    return isar;
  }

  Future<Isar> open() async {
    if (_isar != null) return _isar!;
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open(
      [
        TransactionModelSchema,
        CategoryModelSchema,
        FriendModelSchema,
        UserSettingsModelSchema,
        GoalModelSchema,
      ],
      directory: dir.path,
      name: 'spendly',
    );
    return _isar!;
  }

  Future<void> close() async {
    await _isar?.close();
    _isar = null;
  }
}
