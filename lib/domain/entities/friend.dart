import 'package:equatable/equatable.dart';

/// A person you split expenses with. Identity is [id].
class Friend extends Equatable {
  final String id;
  final String name;
  final String? profileImageUrl;

  /// Optional UPI id for the friend, used when *they* request money from you.
  final String? upiId;

  /// Optional phone number. Present when the friend was created from a device
  /// contact; also used to dedupe the same contact across picks.
  final String? phone;

  /// Whether this person lives in the user's curated Friends list. One-time
  /// split participants picked from contacts are stored with [isSaved] = false
  /// so they can still be split with and settled, but stay out of the Friends
  /// tab until the user explicitly saves them.
  final bool isSaved;

  const Friend({
    required this.id,
    required this.name,
    this.profileImageUrl,
    this.upiId,
    this.phone,
    this.isSaved = true,
  });

  Friend copyWith({
    String? name,
    String? profileImageUrl,
    String? upiId,
    String? phone,
    bool? isSaved,
  }) {
    return Friend(
      id: id,
      name: name ?? this.name,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      upiId: upiId ?? this.upiId,
      phone: phone ?? this.phone,
      isSaved: isSaved ?? this.isSaved,
    );
  }

  @override
  List<Object?> get props =>
      [id, name, profileImageUrl, upiId, phone, isSaved];
}
