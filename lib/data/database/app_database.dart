import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase({
    DatabaseFactory? databaseFactoryOverride,
    this._databasePathOverride,
  }) : _databaseFactory = databaseFactoryOverride ?? databaseFactory;

  static const String defaultDbFileName = 'what_to_eat_today.db';
  static const int schemaVersion = 1;

  final DatabaseFactory _databaseFactory;
  final String? _databasePathOverride;
  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    final String dbPath;
    if (_databasePathOverride != null) {
      dbPath = _databasePathOverride;
    } else {
      final String baseDir = await _databaseFactory.getDatabasesPath();
      dbPath = p.join(baseDir, defaultDbFileName);
    }

    _database = await _databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE app_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        short_name TEXT NOT NULL,
        kind TEXT NOT NULL,
        tag_key TEXT,
        sort_order INTEGER NOT NULL,
        show_in_random_bar INTEGER NOT NULL DEFAULT 1,
        show_in_library_bar INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE foods (
        id TEXT PRIMARY KEY,
        name_zh TEXT NOT NULL,
        name_en TEXT NOT NULL,
        aliases_json TEXT NOT NULL,
        primary_category_id TEXT NOT NULL,
        portion_group TEXT NOT NULL,
        nutrition_tags_json TEXT NOT NULL,
        image_path TEXT NOT NULL,
        image_license TEXT NOT NULL,
        edible_part TEXT NOT NULL,
        default_state_code TEXT NOT NULL,
        one_line_benefit TEXT NOT NULL,
        key_vitamins_json TEXT NOT NULL,
        key_minerals_json TEXT NOT NULL,
        featured_nutrients_json TEXT NOT NULL,
        why_recommended TEXT NOT NULL,
        body_benefits TEXT NOT NULL,
        fitness_value TEXT NOT NULL,
        eating_suggestions TEXT NOT NULL,
        precautions TEXT NOT NULL,
        allergens_json TEXT NOT NULL,
        data_source TEXT NOT NULL,
        data_version TEXT NOT NULL,
        last_verified_date TEXT NOT NULL,
        review_status TEXT NOT NULL,
        FOREIGN KEY (primary_category_id) REFERENCES categories(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE food_nutrition_states (
        id TEXT PRIMARY KEY,
        food_id TEXT NOT NULL,
        state_code TEXT NOT NULL,
        state_label TEXT NOT NULL,
        weight_basis_label TEXT NOT NULL,
        yield_from_base REAL NOT NULL DEFAULT 1.0,
        energy_kcal REAL,
        protein_g REAL,
        fat_g REAL,
        carbs_g REAL,
        fiber_g REAL,
        typical_serving_min_g REAL NOT NULL,
        typical_serving_max_g REAL NOT NULL,
        reference_note TEXT,
        FOREIGN KEY (food_id) REFERENCES foods(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE favorites (
        food_id TEXT PRIMARY KEY,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (food_id) REFERENCES foods(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE random_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        food_id TEXT NOT NULL,
        category_filter_id TEXT,
        drawn_at INTEGER NOT NULL,
        FOREIGN KEY (food_id) REFERENCES foods(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_foods_category ON foods(primary_category_id)',
    );
    await db.execute(
      'CREATE INDEX idx_foods_review_status ON foods(review_status)',
    );
    await db.execute(
      'CREATE INDEX idx_food_states_food_id ON food_nutrition_states(food_id)',
    );
    await db.execute(
      'CREATE INDEX idx_random_history_drawn_at ON random_history(drawn_at DESC)',
    );
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
