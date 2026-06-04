class Wallet {
  final int? id;
  final int availableUnits;
  final String planType;
  final String expiryDate; // ISO8601 string
  final int isLocked; // 1 for locked, 0 for unlocked

  Wallet({
    this.id,
    required this.availableUnits,
    required this.planType,
    required this.expiryDate,
    required this.isLocked,
  });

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
      availableUnits: map['available_units'],
      planType: map['plan_type'],
      expiryDate: map['expiry_date'],
      isLocked: map['is_locked'],
    );
  }

  bool get isExpired {
    final expiry = DateTime.parse(expiryDate);
    return DateTime.now().isAfter(expiry);
  }
}
