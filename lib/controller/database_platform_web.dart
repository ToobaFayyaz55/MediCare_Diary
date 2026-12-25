import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Browsers run SQLite as WebAssembly and keep the file in IndexedDB.
void setUpDatabasePlatform() => databaseFactory = databaseFactoryFfiWeb;
