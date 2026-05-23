import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/manufacturer.dart';
import '../models/airplane.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'aviadb.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE manufacturers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        country TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE airplanes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        model TEXT NOT NULL,
        passengerCapacity INTEGER NOT NULL,
        maxFuel REAL NOT NULL DEFAULT 10000,
        currentFuel REAL NOT NULL DEFAULT 10000,
        maxFlightRange REAL NOT NULL DEFAULT 5000,
        totalKmFlown REAL NOT NULL DEFAULT 0,
        manufacturer_id INTEGER NOT NULL,
        FOREIGN KEY (manufacturer_id) REFERENCES manufacturers (id)
      )
    ''');

    // Seed default manufacturers — mirrors DataInitializer.java
    final seedManufacturers = [
      {'name': 'Boeing', 'country': 'USA'},
      {'name': 'Airbus', 'country': 'France'},
      {'name': 'Antonov', 'country': 'Ukraine'},
      {'name': 'Embraer', 'country': 'Brazil'},
    ];
    for (final m in seedManufacturers) {
      await db.insert('manufacturers', m);
    }
  }

  // ─── Manufacturer CRUD ───────────────────────────────────────────────

  Future<List<Manufacturer>> getAllManufacturers() async {
    final db = await database;
    final maps = await db.query('manufacturers', orderBy: 'id ASC');
    return maps.map((m) => Manufacturer.fromMap(m)).toList();
  }

  Future<Manufacturer> getManufacturerById(int id) async {
    final db = await database;
    final maps = await db.query(
      'manufacturers',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) {
      throw ArgumentError('Invalid manufacturer Id: $id');
    }
    return Manufacturer.fromMap(maps.first);
  }

  // ─── Airplane CRUD ───────────────────────────────────────────────────

  Future<List<Airplane>> getAllAirplanes() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT a.*, m.name AS manufacturer_name, m.country AS manufacturer_country
      FROM airplanes a
      INNER JOIN manufacturers m ON a.manufacturer_id = m.id
      ORDER BY a.id ASC
    ''');
    return maps.map((m) => Airplane.fromMap(m)).toList();
  }

  Future<Airplane> getAirplaneById(int id) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT a.*, m.name AS manufacturer_name, m.country AS manufacturer_country
      FROM airplanes a
      INNER JOIN manufacturers m ON a.manufacturer_id = m.id
      WHERE a.id = ?
    ''', [id]);
    if (maps.isEmpty) {
      throw ArgumentError('Invalid airplane Id: $id');
    }
    return Airplane.fromMap(maps.first);
  }

  Future<int> insertAirplane(Airplane airplane) async {
    final db = await database;
    return await db.insert('airplanes', airplane.toMap());
  }

  Future<int> updateAirplane(Airplane airplane) async {
    final db = await database;
    return await db.update(
      'airplanes',
      airplane.toMap(),
      where: 'id = ?',
      whereArgs: [airplane.id],
    );
  }

  Future<int> deleteAirplane(int id) async {
    final db = await database;
    return await db.delete(
      'airplanes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Fly the airplane: deduct fuel, add km.
  /// Mirrors AirplaneService.fly() in the Spring Boot app.
  Future<void> flyAirplane(int id, double km) async {
    final airplane = await getAirplaneById(id);
    airplane.fly(km); // throws ArgumentError if not enough fuel
    await updateAirplane(airplane);
  }

  /// Refuel the airplane: add fuel, throws if exceeds capacity.
  /// Mirrors AirplaneService.refuel() in the Spring Boot app.
  Future<void> refuelAirplane(int id, double amount) async {
    final airplane = await getAirplaneById(id);
    airplane.refuel(amount);
    await updateAirplane(airplane);
  }

  /// Fill the airplane's tank to full capacity.
  Future<void> refuelAirplaneToFull(int id) async {
    final airplane = await getAirplaneById(id);
    airplane.refuelToFull();
    await updateAirplane(airplane);
  }
}
