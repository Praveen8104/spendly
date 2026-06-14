import 'package:equatable/equatable.dart';

/// A configured UPI payment handle (e.g. HDFC, GPay) used to build payment
/// request links and QR codes on the Settle Up flow.
class UpiAccount extends Equatable {
  final String id;

  /// Human-friendly label shown in the UI, e.g. "HDFC Bank".
  final String label;

  /// The actual UPI virtual payment address, e.g. "praveen@hdfcbank".
  final String upiId;

  final bool isDefault;

  const UpiAccount({
    required this.id,
    required this.label,
    required this.upiId,
    this.isDefault = false,
  });

  UpiAccount copyWith({
    String? id,
    String? label,
    String? upiId,
    bool? isDefault,
  }) {
    return UpiAccount(
      id: id ?? this.id,
      label: label ?? this.label,
      upiId: upiId ?? this.upiId,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  List<Object?> get props => [id, label, upiId, isDefault];
}
