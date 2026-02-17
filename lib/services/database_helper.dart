import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/category.dart';
import '../models/archive.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;
  static const int _dbVersion = 1;
  static const String _dbName = 'scanner_desa.db';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        color TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE archives (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        nik_owner TEXT,
        category_id INTEGER,
        file_path TEXT NOT NULL,
        thumbnail_path TEXT,
        ocr_content TEXT,
        dusun TEXT,
        is_verified INTEGER DEFAULT 0,
        file_size INTEGER,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');

    // Create index for fast search
    await db.execute(
        'CREATE INDEX idx_archives_nik ON archives (nik_owner)');
    await db.execute(
        'CREATE INDEX idx_archives_category ON archives (category_id)');
    await db.execute(
        'CREATE INDEX idx_archives_created ON archives (created_at DESC)');

    // Insert default categories
    final defaultCategories = [
      {'name': 'Kependudukan', 'icon': 'badge', 'color': '0xFF135BEC'},
      {'name': 'Pertanahan', 'icon': 'map', 'color': '0xFF16A34A'},
      {'name': 'Bansos', 'icon': 'volunteer_activism', 'color': '0xFFEA580C'},
      {'name': 'Surat Keluar', 'icon': 'outgoing_mail', 'color': '0xFF9333EA'},
    ];

    for (final cat in defaultCategories) {
      await db.insert('categories', cat);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Future migrations go here
    }
  }

  // ==================== CATEGORIES ====================

  Future<List<Category>> getCategories() async {
    final db = await database;
    final maps = await db.query('categories');
    return maps.map((map) => Category.fromMap(map)).toList();
  }

  Future<int> getCategoryDocumentCount(int categoryId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM archives WHERE category_id = ?',
      [categoryId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ==================== ARCHIVES ====================

  Future<int> insertArchive(Archive archive) async {
    final db = await database;
    return await db.insert('archives', archive.toMap());
  }

  Future<int> updateArchive(Archive archive) async {
    final db = await database;
    final map = archive.toMap();
    map['updated_at'] = DateTime.now().toIso8601String();
    return await db.update(
      'archives',
      map,
      where: 'id = ?',
      whereArgs: [archive.id],
    );
  }

  Future<int> deleteArchive(int id) async {
    final db = await database;
    return await db.delete('archives', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Archive>> getArchives({int? limit, int? offset}) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT a.*, c.name as category_name
      FROM archives a
      LEFT JOIN categories c ON a.category_id = c.id
      ORDER BY a.created_at DESC
      ${limit != null ? 'LIMIT $limit' : ''}
      ${offset != null ? 'OFFSET $offset' : ''}
    ''');
    return maps.map((map) => Archive.fromMap(map)).toList();
  }

  Future<List<Archive>> getArchivesByCategory(int categoryId) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT a.*, c.name as category_name
      FROM archives a
      LEFT JOIN categories c ON a.category_id = c.id
      WHERE a.category_id = ?
      ORDER BY a.created_at DESC
    ''', [categoryId]);
    return maps.map((map) => Archive.fromMap(map)).toList();
  }

  Future<List<Archive>> searchArchives(String query) async {
    final db = await database;
    final searchTerm = '%$query%';
    final maps = await db.rawQuery('''
      SELECT a.*, c.name as category_name
      FROM archives a
      LEFT JOIN categories c ON a.category_id = c.id
      WHERE a.title LIKE ? OR a.nik_owner LIKE ? OR a.ocr_content LIKE ?
      ORDER BY a.created_at DESC
    ''', [searchTerm, searchTerm, searchTerm]);
    return maps.map((map) => Archive.fromMap(map)).toList();
  }

  Future<Archive?> getArchiveById(int id) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT a.*, c.name as category_name
      FROM archives a
      LEFT JOIN categories c ON a.category_id = c.id
      WHERE a.id = ?
    ''', [id]);
    if (maps.isEmpty) return null;
    return Archive.fromMap(maps.first);
  }

  // ==================== STATISTICS ====================

  Future<int> getTotalArchiveCount() async {
    final db = await database;
    final result =
        await db.rawQuery('SELECT COUNT(*) as count FROM archives');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<Map<String, int>> getCountPerCategory() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT c.name, COUNT(a.id) as count
      FROM categories c
      LEFT JOIN archives a ON c.id = a.category_id
      GROUP BY c.id, c.name
    ''');
    final result = <String, int>{};
    for (final map in maps) {
      result[map['name'] as String] = (map['count'] as int?) ?? 0;
    }
    return result;
  }

  Future<Map<String, int>> getMonthlyStats({int months = 6}) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT strftime('%Y-%m', created_at) as month, COUNT(*) as count
      FROM archives
      WHERE created_at >= date('now', '-$months months')
      GROUP BY month
      ORDER BY month ASC
    ''');
    final result = <String, int>{};
    for (final map in maps) {
      result[map['month'] as String] = (map['count'] as int?) ?? 0;
    }
    return result;
  }

  Future<int> getTotalStorageSize() async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT COALESCE(SUM(file_size), 0) as total FROM archives');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
