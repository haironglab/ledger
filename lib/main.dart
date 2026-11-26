import 'package:material_ui/material_ui.dart';

import 'data/db/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = await AppDatabase.instance.database;
  final rows = await db.query('categories', orderBy: 'type, sort_order');
  debugPrint('SQLite 初始化成功，当前分类数量: ${rows.length}');

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '记账本',
      home: Scaffold(
        appBar: AppBar(title: const Text('明细')),
        body: const Center(child: Text('本月暂无账单，点击右下角 + 记一笔')),
        floatingActionButton: FloatingActionButton(
          onPressed: () {},
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
