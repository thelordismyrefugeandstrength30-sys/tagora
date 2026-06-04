class Campaign {
  final int? id;
  final String name;
  final String markerCode;
  final int lastMentionedIndex;
  final String status;
  final String? mediaPath;

  Campaign({
    this.id,
    required this.name,
    required this.markerCode,
    this.lastMentionedIndex = 0,
    this.status = 'active',
    this.mediaPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'marker_code': markerCode,
      'last_mentioned_index': lastMentionedIndex,
      'status': status,
      'media_path': mediaPath,
    };
  }

  factory Campaign.fromMap(Map<String, dynamic> map) {
    return Campaign(
      id: map['id'],
      name: map['name'],
      markerCode: map['marker_code'],
      lastMentionedIndex: map['last_mentioned_index'] ?? 0,
      status: map['status'] ?? 'active',
      mediaPath: map['media_path'],
    );
  }
}
