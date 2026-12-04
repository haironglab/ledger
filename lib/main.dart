import 'package:material_ui/material_ui.dart';

import 'data/db/app_database.dart';
import 'ui/home_shell.dart';
import 'ui/ledger_load_error.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '轻记',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF26A69A)),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(centerTitle: true),
      ),
      home: const _LedgerStartup(),
    );
  }
}

class _LedgerStartup extends StatefulWidget {
  const _LedgerStartup();

  @override
  State<_LedgerStartup> createState() => _LedgerStartupState();
}

class _LedgerStartupState extends State<_LedgerStartup> {
  late Future<void> _startup = _openLedger();

  Future<void> _openLedger() async {
    try {
      await AppDatabase.instance.database;
    } catch (error) {
      debugPrint('打开账本失败: $error');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _startup,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: LedgerLoadError(
              message: '无法打开本地账本，请重试。',
              onRetry: () {
                final startup = _openLedger();
                setState(() {
                  _startup = startup;
                });
              },
            ),
          );
        }
        return const HomeShell();
      },
    );
  }
}
