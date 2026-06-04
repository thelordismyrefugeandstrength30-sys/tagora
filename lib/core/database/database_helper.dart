import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../data/models/campaign.dart';
import '../../data/models/lead.dart';
import '../../data/models/wallet.dart';
import '../../data/models/user_profile.dart';
import '../../services/secure_storage_service.dart';
import 'dart:convert';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  final _secureStorage = SecureStorageService.instance;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tagora_v5_stable.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 5,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
      onConfigure: _onConfigure,
    );
  }

  // CRITICAL FIX: Removed WAL Pragma which causes 'SQLITE_OK' exceptions on some Android builds.
  // We use standard persistence for maximum stability.
  static Future _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS contact_lists (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        marker_code TEXT NOT NULL UNIQUE,
        global_prefix TEXT NOT NULL DEFAULT '+234',
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS saved_leads (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        list_id INTEGER NOT NULL,
        original_name TEXT NOT NULL,
        phone_number TEXT NOT NULL,
        FOREIGN KEY (list_id) REFERENCES contact_lists (id) ON DELETE CASCADE
      )
    ''');
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
CREATE TABLE campaigns (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  marker_code TEXT NOT NULL UNIQUE,
  campaign_type TEXT NOT NULL DEFAULT 'standard',
  scheduled_time TEXT,
  drip_interval_minutes INTEGER,
  csv_path TEXT,
  media_path TEXT,
  vault_media_path TEXT,
  global_prefix TEXT NOT NULL DEFAULT '+234',
  total_leads INTEGER NOT NULL DEFAULT 0,
  last_mentioned_index INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'draft',
  config_json TEXT,
  execution_window TEXT,
  priority INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
)
''');

    await db.execute('''
CREATE TABLE leads (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  campaign_id INTEGER NOT NULL,
  original_name TEXT NOT NULL,
  phone_number TEXT NOT NULL,
  batch_group INTEGER NOT NULL,
  is_whatsapp_active INTEGER NOT NULL DEFAULT 1,
  FOREIGN KEY (campaign_id) REFERENCES campaigns (id) ON DELETE CASCADE
)
''');

    await db.execute('''
CREATE TABLE lead_analytics (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lead_id INTEGER NOT NULL UNIQUE,
  attempt_count INTEGER NOT NULL DEFAULT 0,
  last_error TEXT,
  is_verified INTEGER NOT NULL DEFAULT 0,
  last_updated TEXT NOT NULL,
  FOREIGN KEY (lead_id) REFERENCES leads (id) ON DELETE CASCADE
)
''');

    await db.execute('''
CREATE TABLE device_sync (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  device_id TEXT NOT NULL UNIQUE
)
''');

    await db.execute('''
CREATE TABLE user_profile (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  primary_number TEXT NOT NULL,
  is_biometric_enabled INTEGER NOT NULL DEFAULT 1
)
''');

    await db.execute('''
CREATE TABLE IF NOT EXISTS companion_session (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  client_id TEXT UNIQUE,
  noise_private_key BLOB,
  noise_public_key BLOB,
  noise_ephemeral_key BLOB,
  auth_token TEXT,
  server_token TEXT,
  session_keys_json TEXT,
  linked_number TEXT,
  is_active INTEGER DEFAULT 0,
  created_at TEXT
)
''');

    await _createIndexes(db);
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute('CREATE INDEX IF NOT EXISTS idx_campaign_status ON campaigns (status)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_campaign_marker ON campaigns (marker_code)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_leads_campaign ON leads (campaign_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_leads_phone ON leads (phone_number)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_analytics_lead ON lead_analytics (lead_id)');
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 5) {
      await db.execute('''
      CREATE TABLE IF NOT EXISTS companion_session (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id TEXT UNIQUE,
        noise_private_key BLOB,
        noise_public_key BLOB,
        noise_ephemeral_key BLOB,
        auth_token TEXT,
        server_token TEXT,
        session_keys_json TEXT,
        linked_number TEXT,
        is_active INTEGER DEFAULT 0,
        created_at TEXT
      )
      ''');
    }
  }

  // ─── Campaign Methods ───────────────────────────────────────────────────────

  Future<Campaign> createCampaign(Campaign campaign) async {
    final db = await database;
    final map = campaign.toMap()..remove('id');
    final id = await db.insert('campaigns', map);
    return campaign.copyWith(id: id);
  }

  Future<Campaign?> getCampaign(int id) async {
    final db = await database;
    final maps = await db.query('campaigns', where: 'id = ?', whereArgs: [id]);
    if (maps.isNotEmpty) return Campaign.fromMap(maps.first);
    return null;
  }

  Future<List<Campaign>> getAllCampaigns() async {
    final db = await database;
    final result = await db.query('campaigns', orderBy: 'created_at DESC');
    return result.map((m) => Campaign.fromMap(m)).toList();
  }

  Future<Campaign?> getActiveCampaign() async {
    final db = await database;
    final result = await db.query(
      'campaigns',
      where: "status IN ('running', 'paused')",
      limit: 1,
    );
    if (result.isNotEmpty) return Campaign.fromMap(result.first);
    return null;
  }

  Future<Campaign?> getDraftCampaign() async {
    final db = await database;
    final result = await db.query(
      'campaigns',
      where: "status = 'draft'",
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (result.isNotEmpty) return Campaign.fromMap(result.first);
    return null;
  }

  Future<int> updateCampaign(Campaign campaign) async {
    final db = await database;
    return db.update('campaigns', campaign.toMap(), where: 'id = ?', whereArgs: [campaign.id]);
  }

  Future<bool> isMarkerCodeUnique(String markerCode, {int? excludeId}) async {
    final db = await database;
    final whereArgs = excludeId != null ? [markerCode, excludeId] : [markerCode];
    final where = excludeId != null
        ? "marker_code = ? AND id != ? AND status != 'archived'"
        : "marker_code = ? AND status != 'archived'";
    final maps = await db.query('campaigns', where: where, whereArgs: whereArgs);
    return maps.isEmpty;
  }

  Future<void> archiveCampaign(int campaignId) async {
    final db = await database;
    await db.update('campaigns', {'status': 'archived'}, where: 'id = ?', whereArgs: [campaignId]);
    await db.delete('leads', where: 'campaign_id = ?', whereArgs: [campaignId]);
  }

  Future<void> deleteCampaign(int campaignId) async {
    final db = await database;
    await db.delete('campaigns', where: 'id = ?', whereArgs: [campaignId]);
  }

  // ─── Lead Methods ──────────────────────────────────────────────────────────

  Future<void> createLeadsBatch(List<Lead> leads) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final lead in leads) {
        batch.insert('leads', lead.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Lead>> getLeadsForCampaign(int campaignId, {int? offset, int? limit}) async {
    final db = await database;
    final result = await db.query(
      'leads',
      where: 'campaign_id = ?',
      whereArgs: [campaignId],
      orderBy: 'batch_group ASC',
      offset: offset,
      limit: limit,
    );
    return result.map((m) => Lead.fromMap(m)).toList();
  }

  Future<void> clearLeadsForCampaign(int campaignId) async {
    final db = await database;
    await db.delete('leads', where: 'campaign_id = ?', whereArgs: [campaignId]);
  }

  // ─── Wallet Methods (Encrypted) ───────────────────────────────────────────

  Future<Wallet> getWallet({String? deviceId}) async {
    final walletStr = await _secureStorage.read(key: 'secure_wallet');
    if (walletStr != null) {
      return Wallet.fromMap(json.decode(walletStr));
    }

    bool hasReceivedBefore = false;
    if (deviceId != null) {
      final db = await database;
      final maps = await db.query('device_sync', where: 'device_id = ?', whereArgs: [deviceId]);
      hasReceivedBefore = maps.isNotEmpty;
    }

    final initialUnits = hasReceivedBefore ? 0 : 50;
    final plan = hasReceivedBefore ? 'Restricted' : 'Free';

    if (!hasReceivedBefore && deviceId != null) {
      final db = await database;
      await db.insert('device_sync', {'device_id': deviceId}, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    final defaultWallet = Wallet(
      id: 1,
      availableUnits: initialUnits,
      planType: plan,
      expiryDate: DateTime.now().add(const Duration(days: 30)).toIso8601String(),
      isLocked: 0,
    );
    await updateWallet(defaultWallet);
    return defaultWallet;
  }

  Future<void> updateWallet(Wallet wallet) async {
    await _secureStorage.write(key: 'secure_wallet', value: json.encode(wallet.toMap()));
  }

  Future<void> deductUnits(int amount) async {
    final wallet = await getWallet();
    if (wallet.availableUnits >= amount) {
      await updateWallet(wallet.copyWith(availableUnits: wallet.availableUnits - amount));
    }
  }

  // ─── User Profile ────────────────────────────────────────────────────────────

  Future<UserProfile?> getUserProfile() async {
    final db = await database;
    final maps = await db.query('user_profile', limit: 1);
    if (maps.isNotEmpty) return UserProfile.fromMap(maps.first);
    return null;
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    final db = await database;
    await db.insert('user_profile', profile.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> logLeadAttempt(int leadId, {String? error}) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.rawInsert('''
      INSERT INTO lead_analytics (lead_id, attempt_count, last_error, last_updated)
      VALUES (?, 1, ?, ?)
      ON CONFLICT(lead_id) DO UPDATE SET
        attempt_count = attempt_count + 1,
        last_error = excluded.last_error,
        last_updated = excluded.last_updated
    ''', [leadId, error, now]);
  }

  // ─── CRM Contact List Methods ──────────────────────────────────────────────
  
  Future<List<Map<String, dynamic>>> getContactLists() async {
    final db = await database;
    return db.query('contact_lists', orderBy: 'created_at DESC');
  }

  Future<int> createContactList(String name, String markerCode, String prefix) async {
    final db = await database;
    return db.insert('contact_lists', {
      'name': name,
      'marker_code': markerCode,
      'global_prefix': prefix,
      'created_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> saveLeadsForList(int listId, List<Lead> leads) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final lead in leads) {
        batch.insert('saved_leads', {
          'list_id': listId,
          'original_name': lead.originalName,
          'phone_number': lead.phoneNumber,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Lead>> getLeadsForList(int listId, int campaignId) async {
    final db = await database;
    final maps = await db.query('saved_leads', where: 'list_id = ?', whereArgs: [listId]);
    List<Lead> leads = [];
    int totalCount = 0;
    for (final m in maps) {
      leads.add(Lead(
        campaignId: campaignId,
        originalName: m['original_name'] as String,
        phoneNumber: m['phone_number'] as String,
        batchGroup: (totalCount / 5).floor(),
      ));
      totalCount++;
    }
    return leads;
  }

  Future<void> deleteContactList(int listId) async {
    final db = await database;
    await db.delete('contact_lists', where: 'id = ?', whereArgs: [listId]);
  }

  // ─── Local Companion Session Methods ───────────────────────────────────────

  Future<void> saveCompanionSession(Map<String, dynamic> session) async {
    final db = await database;
    await db.insert('companion_session', session, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getActiveCompanionSession() async {
    final db = await database;
    final list = await db.query('companion_session', where: 'is_active = 1', limit: 1);
    if (list.isNotEmpty) return list.first;
    return null;
  }

  Future<void> clearCompanionSessions() async {
    final db = await database;
    await db.delete('companion_session');
  }

  Future<void> close() async {
    final db = await database;
    db.close();
    _database = null;
  }
}
