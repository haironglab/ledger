import 'dart:io';

import 'package:ledger_app/data/db/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 将 sqflite 切换到 FFI 实现，供单元测试/Widget 测试在无平台通道环境下使用。
void initTestDatabase() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
}

/// 关闭单例连接并删除测试数据库文件，保证每个测试从干净状态开始。
Future<void> resetTestDatabase() async {
  await AppDatabase.instance.close();
  final dir = await databaseFactory.getDatabasesPath();
  for (final suffix in const ['', '-journal', '-wal', '-shm']) {
    final file = File(p.join(dir, 'ledger.db$suffix'));
    if (await file.exists()) {
      await file.delete();
    }
  }
}
