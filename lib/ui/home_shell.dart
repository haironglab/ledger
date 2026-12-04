import 'package:material_ui/material_ui.dart';

import '../utils/date_util.dart';
import 'add_edit_transaction_page.dart';
import 'routes.dart';
import 'stats_page.dart';
import 'transactions_page.dart';

/// 主框架：底部导航（明细 / 统计）+ 悬浮按钮唤起「记一笔」。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  late int _year;
  late int _month;

  final GlobalKey<TransactionsPageState> _transactionsKey =
      GlobalKey<TransactionsPageState>();
  final GlobalKey<StatsPageState> _statsKey = GlobalKey<StatsPageState>();

  @override
  void initState() {
    super.initState();
    final now = DateUtil.clampToSupportedDate(DateTime.now());
    _year = now.year;
    _month = now.month;
  }

  void _onMonthChanged(int year, int month) {
    setState(() {
      _year = year;
      _month = month;
    });
  }

  Future<void> _openAdd() async {
    final saved = await Navigator.of(context)
        .push<bool>(slideUpRoute(const AddEditTransactionPage()));
    if (saved == true && mounted) _refreshLedger();
  }

  void _refreshLedger() {
    _transactionsKey.currentState?.reload();
    _statsKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_tabIndex == 0 ? '明细' : '统计')),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          TransactionsPage(
            key: _transactionsKey,
            year: _year,
            month: _month,
            onMonthChanged: _onMonthChanged,
            onLedgerChanged: _refreshLedger,
          ),
          StatsPage(
            key: _statsKey,
            year: _year,
            month: _month,
            onMonthChanged: _onMonthChanged,
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (index) => setState(() => _tabIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: '明细'),
          BottomNavigationBarItem(icon: Icon(Icons.pie_chart), label: '统计'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAdd,
        tooltip: '记一笔',
        child: const Icon(Icons.add),
      ),
    );
  }
}
