class Wallet {
  final int? id;
  final int availableUnits;
  final String planType;
  final String expiryDate;
  final int isLocked;

  Wallet({
    this.id,
    required this.availableUnits,
    required this.planType,
    required this.expiryDate,
    required this.isLocked,
  });

  bool get isExpired {
    final expiry = DateTime.parse(expiryDate);
    return DateTime.now().isAfter(expiry);
  }

  bool get isActive => !isExpired && isLocked == 0;

  Wallet copyWith({
    int? id,
    int? availableUnits,
    String? planType,
    String? expiryDate,
    int? isLocked,
  }) {
    return Wallet(
      id: id ?? this.id,
      availableUnits: availableUnits ?? this.availableUnits,
      planType: planType ?? this.planType,
      expiryDate: expiryDate ?? this.expiryDate,
      isLocked: isLocked ?? this.isLocked,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'available_units': availableUnits,
      'plan_type': planType,
      'expiry_date': expiryDate,
      'is_locked': isLocked,
    };
  }

  factory Wallet.fromMap(Map<String, dynamic> map) {
    return Wallet(
      id: map['id'],
      availableUnits: map['available_units'] ?? 0,
      planType: map['plan_type'] ?? 'Free',
      expiryDate: map['expiry_date'] ?? DateTime.now().toIso8601String(),
      isLocked: map['is_locked'] ?? 0,
    );
  }
}
