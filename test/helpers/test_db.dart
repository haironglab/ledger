import 'dart:io';

import 'package:ledger_app/data/db/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late Directory _directory;

void initTestDatabase() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfiNoIsolate;
}

/// 使用独立临时目录，避免并行测试读写、删除同一个账本。
Future<void> setUpTestDatabase() async {
  _directory = await Directory.systemTemp.createTemp('qingji-test-');
  await databaseFactory.setDatabasesPath(_directory.path);
}

Future<void> tearDownTestDatabase() async {
  await AppDatabase.instance.close();
  await _directory.delete(recursive: true);
}
