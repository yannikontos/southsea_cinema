import 'package:path/path.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:sqflite/sqflite.dart';

class CinemaDatabase {
  CinemaDatabase._internal();

  static final CinemaDatabase instance = CinemaDatabase._internal();

  static Database? _database;

  void setDatabase(Database? db) {
    _database = db;
  }

  Future<Database> get database async {
    final Database? cachedDatabase = _database;
    if (cachedDatabase != null) {
      return cachedDatabase;
    }
    final Database db = await _initDB('cinema_data.db');
    _database = db;
    return db;
  }

  Future<Database> _initDB(String fileName) async {
    final String folder = await getDatabasesPath();
    final String filePath = join(folder, fileName);
    final Database db = await openDatabase(
      filePath,
      version: 2,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: (
        Database db,
        int oldVersion,
        int newVersion,
      ) =>
          createTables(db, newVersion),
    );
    return db;
  }

  Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        booking_number INTEGER NOT NULL,
        summary TEXT NOT NULL,
        total REAL NOT NULL,
        date TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS booking_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        booking_id INTEGER NOT NULL,
        movie_title TEXT NOT NULL,
        screening_time TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        line_total REAL NOT NULL,
        FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createDB(Database db, int version) async {
    await createTables(db, version);
    await db.insert('bookings', <String, Object?>{
      'booking_number': 2,
      'summary': 'a summary about a potential movie',
      'total': 23.00,
      'date': '01 Dec 2026 16:56',
    });
    await db.insert('bookings', <String, Object?>{
      'booking_number': 1,
      'summary': 'Another entry about another potential movie',
      'total': 4.50,
      'date': '01 Jan 2027 17:56',
    });
    await db.insert('bookings', <String, Object?>{
      'booking_number': 0,
      'summary': 'A third and final entry about another movie',
      'total': 30.00,
      'date': '01 Feb 2027 18:56',
    });
  }

  Future<int> insertBooking(Booking booking) async {
    final Database db = await database;
    return db.transaction((Transaction transaction) async {
      final int bookingId = await transaction.insert(
        'bookings',
        booking.toMap(),
      );
      for (final BookingItem item in booking.items) {
        await transaction.insert('booking_items', <String, Object?>{
          ...item.toMap(),
          'booking_id': bookingId,
        });
      }
      return bookingId;
    });
  }

  Future<List<Booking>> getAllBookings() async {
    final Database db = await database;
    final List<Map<String, Object?>> records = await db.query(
      'bookings',
      orderBy: 'booking_number DESC',
    );
    if (records.isEmpty) {
      return <Booking>[];
    }

    final List<int> bookingIds =
        records.map((Map<String, Object?> row) => row['id'] as int).toList();
    final String placeholders =
        List<String>.filled(bookingIds.length, '?').join(', ');
    final List<Map<String, Object?>> itemRecords = await db.rawQuery(
      'SELECT * FROM booking_items '
      'WHERE booking_id IN ($placeholders) ORDER BY id ASC',
      bookingIds,
    );
    final Map<int, List<BookingItem>> itemsByBookingId =
        <int, List<BookingItem>>{};
    for (final Map<String, Object?> row in itemRecords) {
      final int bookingId = row['booking_id'] as int;
      (itemsByBookingId[bookingId] ??= <BookingItem>[]).add(
        BookingItem.fromMap(row),
      );
    }

    return records.map((Map<String, Object?> row) {
      final int bookingId = row['id'] as int;
      return Booking.fromMap(
        row,
        items: itemsByBookingId[bookingId] ?? const <BookingItem>[],
      );
    }).toList();
  }

  Future<int> getNextBookingNumber() async {
    final Database db = await database;
    final List<Map<String, Object?>> records = await db.rawQuery(
      'SELECT MAX(booking_number) as max_num FROM bookings',
    );
    if (records.isEmpty) {
      return 0;
    }
    final Object? maxValue = records[0]['max_num'];
    if (maxValue == null) {
      return 0;
    }
    final int currentMax = maxValue as int;
    return currentMax + 1;
  }

  Future<void> close() async {
    final Database? cachedDatabase = _database;
    if (cachedDatabase != null) {
      await cachedDatabase.close();
      _database = null;
    }
  }
}
