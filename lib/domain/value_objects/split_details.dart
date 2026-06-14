import 'package:equatable/equatable.dart';

import 'money.dart';

/// Describes how a single friend participates in a split transaction.
///
/// A transaction can carry one [SplitDetails] per friend involved. Compared by
/// value so two identical shares are considered equal.
class SplitDetails extends Equatable {
  final String friendId;

  /// The amount this friend owes (or is owed) for the parent transaction.
  final Money friendShareAmount;

  final bool isSettled;

  /// Direction of the debt. `false` (default): the friend owes the user this
  /// share (the user paid). `true`: the user owes the friend this share (the
  /// friend paid).
  final bool owedByUser;

  const SplitDetails({
    required this.friendId,
    required this.friendShareAmount,
    this.isSettled = false,
    this.owedByUser = false,
  });

  SplitDetails copyWith({
    String? friendId,
    Money? friendShareAmount,
    bool? isSettled,
    bool? owedByUser,
  }) {
    return SplitDetails(
      friendId: friendId ?? this.friendId,
      friendShareAmount: friendShareAmount ?? this.friendShareAmount,
      isSettled: isSettled ?? this.isSettled,
      owedByUser: owedByUser ?? this.owedByUser,
    );
  }

  SplitDetails markSettled() => copyWith(isSettled: true);

  @override
  List<Object?> get props =>
      [friendId, friendShareAmount, isSettled, owedByUser];
}
