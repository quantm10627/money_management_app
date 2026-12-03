import 'package:expense_app/data/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Mở một DB SQLite trong bộ nhớ (qua FFI) với schema thật của app.
Future<Database> openTestDatabase() {
  sqfliteFfiInit();
  return AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
}
