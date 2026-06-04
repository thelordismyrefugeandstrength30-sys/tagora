class Lead {
  final int? id;
  final int campaignId;
  final String originalName;
  final String phoneNumber;
  final int batchGroup;

  Lead({
    this.id,
    required this.campaignId,
    required this.originalName,
    required this.phoneNumber,
    required this.batchGroup,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'campaign_id': campaignId,
      'original_name': originalName,
      'phone_number': phoneNumber,
      'batch_group': batchGroup,
    };
  }

  factory Lead.fromMap(Map<String, dynamic> map) {
    return Lead(
      id: map['id'],
      campaignId: map['campaign_id'],
      originalName: map['original_name'],
      phoneNumber: map['phone_number'],
      batchGroup: map['batch_group'],
    );
  }
}
