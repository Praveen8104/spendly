import 'package:isar_community/isar.dart';

import '../../core/utils/fast_hash.dart';
import '../../domain/entities/friend.dart';

part 'friend_model.g.dart';

@collection
class FriendModel {
  Id get isarId => fastHash(id);

  @Index(unique: true, replace: true)
  late String id;

  late String name;
  String? profileImageUrl;
  String? upiId;
  String? phone;

  /// Defaults to true so friends saved before this field existed stay visible.
  bool isSaved = true;

  FriendModel();

  factory FriendModel.fromDomain(Friend f) {
    return FriendModel()
      ..id = f.id
      ..name = f.name
      ..profileImageUrl = f.profileImageUrl
      ..upiId = f.upiId
      ..phone = f.phone
      ..isSaved = f.isSaved;
  }

  Friend toDomain() {
    return Friend(
      id: id,
      name: name,
      profileImageUrl: profileImageUrl,
      upiId: upiId,
      phone: phone,
      isSaved: isSaved,
    );
  }
}
