class UserProfile {
  final int? id;
  final String primaryNumber;

  UserProfile({
    this.id,
    required this.primaryNumber,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'primary_number': primaryNumber,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'],
      primaryNumber: map['primary_number'],
    );
  }
}
