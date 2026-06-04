import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../data/models/campaign.dart';
import '../../data/models/lead.dart';
import '../../data/models/wallet.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tagora.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const intType = 'INTEGER NOT NULL';
    const nullableTextType = 'TEXT';

    await db.execute('''
CREATE TABLE campaigns (
  id $idType,
  name $textType,
  marker_code $textType UNIQUE,
  last_mentioned_index $intType,
  status $textType,
  media_path $nullableTextType
  )
''');

    await db.execute('''
CREATE TABLE leads (
  id $idType,
  campaign_id $intType,
  original_name $textType,
  phone_number $textType,
  batch_group $intType,
  FOREIGN KEY (campaign_id) REFERENCES campaigns (id) ON DELETE CASCADE
  )
''');

    await db.execute('''
CREATE TABLE wallet (
  id $idType,
  available_units $intType,
  plan_type $textType,
  expiry_date $textType,
  is_locked $intType
  )
''');

    // Initialize with free tier
    await db.insert('wallet', {
      'available_units': 50,
      'plan_type': 'Free',
      'expiry_date': DateTime.now().add(const Duration(days: 30)).toIso8601String(),
      'is_locked': 0,
    });
  }

  // Campaign Methods
  Future<Campaign> createCampaign(Campaign campaign) async {
    final db = await instance.database;
    final id = await db.insert('campaigns', campaign.toMap());
    return Campaign(
      id: id,
      name: campaign.name,
      markerCode: campaign.markerCode,
      lastMentionedIndex: campaign.lastMentionedIndex,
      status: campaign.status,
      mediaPath: campaign.mediaPath,
    );
  }

  Future<Campaign?> getCampaign(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'campaigns',
      columns: ['id', 'name', 'marker_code', 'last_mentioned_index', 'status', 'media_path'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Campaign.fromMap(maps.first);
    } else {
      return null;
    }
  }
  
  Future<bool> isMarkerCodeUnique(String markerCode) async {
    final db = await instance.database;
    final maps = await db.query(
      'campaigns',
      where: 'marker_code = ? AND status = ?',
      whereArgs: [markerCode, 'active'],
    );
    return maps.isEmpty;
  }

  Future<int> updateCampaign(Campaign campaign) async {
    final db = await instance.database;
    return db.update(
      'campaigns',
      campaign.toMap(),
      where: 'id = ?',
      whereArgs: [campaign.id],
    );
  }

  Future<List<Campaign>> getActiveCampaigns() async {
    final db = await instance.database;
    final result = await db.query('campaigns', where: 'status = ?', whereArgs: ['active']);
    return result.map((json) => Campaign.fromMap(json)).toList();
  }

  // Lead Methods
  Future<void> createLeadsBatch(List<Lead> leads) async {
    final db = await instance.database;
    Batch batch = db.batch();
    for (var lead in leads) {
      batch.insert('leads', lead.toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<List<Lead>> getLeadsForCampaign(int campaignId) async {
    final db = await instance.database;
    final result = await db.query('leads', where: 'campaign_id = ?', whereArgs: [campaignId], orderBy: 'batch_group ASC');
    return result.map((json) => Lead.fromMap(json)).toList();
  }
  
  Future<void> clearLeadsForCampaign(int campaignId) async {
    final db = await instance.database;
    await db.delete('leads', where: 'campaign_id = ?', whereArgs: [campaignId]);
  }

  // Wallet Methods
  Future<Wallet> getWallet() async {
    final db = await instance.database;
    final maps = await db.query('wallet', limit: 1);
    if (maps.isNotEmpty) {
      return Wallet.fromMap(maps.first);
    }
    throw Exception('Wallet not initialized');
  }

  Future<void> updateWallet(Wallet wallet) async {
    final db = await instance.database;
    await db.update(
      'wallet',
      wallet.toMap(),
      where: 'id = ?',
      whereArgs: [wallet.id],
    );
  }

  Future<void> deductUnits(int amount) async {
    final db = await instance.database;
    final wallet = await getWallet();
    if (wallet.availableUnits >= amount) {
      final updatedWallet = Wallet(
        id: wallet.id,
        availableUnits: wallet.availableUnits - amount,
        planType: wallet.planType,
        expiryDate: wallet.expiryDate,
        isLocked: wallet.isLocked,
      );
      await updateWallet(updatedWallet);
    }
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
