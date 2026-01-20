// sqflite_stub.dart - Stub pour sqflite sur le web
class Database {
  Future<int> insert(String table, Map<String, dynamic> values) async => 0;
  Future<List<Map<String, dynamic>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<dynamic>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async => [];
  Future<int> delete(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async => 0;
  Future<void> execute(String sql, [List<dynamic>? arguments]) async {}
}

Future<String> getDatabasesPath() async => '';

Future<Database> openDatabase(
  String path, {
  int? version,
  Function(Database, int)? onCreate,
  Function(Database, int, int)? onUpgrade,
}) async {
  return Database();
}
