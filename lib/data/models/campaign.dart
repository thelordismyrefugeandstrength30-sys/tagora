import 'dart:convert';

class Campaign {
  final int? id;
  final String name;
  final String markerCode;
  final String campaignType; // 'standard', 'scheduled', 'drip'
  final String? scheduledTime;
  final int? dripIntervalMinutes;
  final String? csvPath;
  final String? mediaPath;
  final String? vaultMediaPath;
  final String globalPrefix;
  final int totalLeads;
  final int lastMentionedIndex;
  final String status; // 'draft', 'ready', 'running', 'paused', 'complete', 'archived'
  final String createdAt;
  
  // SaaS v4 Additions
  final String? configJson; // JSON for jitter settings, cooldowns, etc.
  final String? executionWindow; // e.g., "09:00-17:00"
  final int priority; // 0-5

  Campaign({
    this.id,
    required this.name,
    required this.markerCode,
    this.campaignType = 'standard',
    this.scheduledTime,
    this.dripIntervalMinutes,
    this.csvPath,
    this.mediaPath,
    this.vaultMediaPath,
    this.globalPrefix = '+234',
    this.totalLeads = 0,
    this.lastMentionedIndex = 0,
    this.status = 'draft',
    this.configJson,
    this.executionWindow,
    this.priority = 0,
    String? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  double get completionPercent => totalLeads > 0 ? lastMentionedIndex / totalLeads : 0.0;

  Campaign copyWith({
    int? id,
    String? name,
    String? markerCode,
    String? campaignType,
    String? scheduledTime,
    int? dripIntervalMinutes,
    String? csvPath,
    String? mediaPath,
    String? vaultMediaPath,
    String? globalPrefix,
    int? totalLeads,
    int? lastMentionedIndex,
    String? status,
    String? configJson,
    String? executionWindow,
    int? priority,
    String? createdAt,
  }) {
    return Campaign(
      id: id ?? this.id,
      name: name ?? this.name,
      markerCode: markerCode ?? this.markerCode,
      campaignType: campaignType ?? this.campaignType,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      dripIntervalMinutes: dripIntervalMinutes ?? this.dripIntervalMinutes,
      csvPath: csvPath ?? this.csvPath,
      mediaPath: mediaPath ?? this.mediaPath,
      vaultMediaPath: vaultMediaPath ?? this.vaultMediaPath,
      globalPrefix: globalPrefix ?? this.globalPrefix,
      totalLeads: totalLeads ?? this.totalLeads,
      lastMentionedIndex: lastMentionedIndex ?? this.lastMentionedIndex,
      status: status ?? this.status,
      configJson: configJson ?? this.configJson,
      executionWindow: executionWindow ?? this.executionWindow,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'marker_code': markerCode,
      'campaign_type': campaignType,
      'scheduled_time': scheduledTime,
      'drip_interval_minutes': dripIntervalMinutes,
      'csv_path': csvPath,
      'media_path': mediaPath,
      'vault_media_path': vaultMediaPath,
      'global_prefix': globalPrefix,
      'total_leads': totalLeads,
      'last_mentioned_index': lastMentionedIndex,
      'status': status,
      'config_json': configJson,
      'execution_window': executionWindow,
      'priority': priority,
      'created_at': createdAt,
    };
  }

  factory Campaign.fromMap(Map<String, dynamic> map) {
    return Campaign(
      id: map['id'],
      name: map['name'] ?? '',
      markerCode: map['marker_code'] ?? '',
      campaignType: map['campaign_type'] ?? 'standard',
      scheduledTime: map['scheduled_time'],
      dripIntervalMinutes: map['drip_interval_minutes'],
      csvPath: map['csv_path'],
      mediaPath: map['media_path'],
      vaultMediaPath: map['vault_media_path'],
      globalPrefix: map['global_prefix'] ?? '+234',
      totalLeads: map['total_leads'] ?? 0,
      lastMentionedIndex: map['last_mentioned_index'] ?? 0,
      status: map['status'] ?? 'draft',
      configJson: map['config_json'],
      executionWindow: map['execution_window'],
      priority: map['priority'] ?? 0,
      createdAt: map['created_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> get config => configJson != null ? json.decode(configJson!) : {};
}
