import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/dao/ledger_repository.dart';
import '../models/category.dart';
import '../models/summary.dart';
import '../models/transaction.dart';
import '../utils/date_util.dart';
import '../utils/icons.dart';
import '../utils/money.dart';
import '../utils/motion.dart';
import 'add_edit_transaction_page.dart';
import 'confirm_delete_transaction.dart';
import 'ledger_load_error.dart';
import 'month_switcher.dart';
import 'pressable.dart';
import 'routes.dart';

class TransactionsPage extends StatefulWidget {
  final int year;
  final int month;
  final void Function(int year, int month) onMonthChanged;
  final VoidCallback onLedgerChanged;

  const TransactionsPage({
    super.key,
    required this.year,
    required this.month,
    required this.onMonthChanged,
    required this.onLedgerChanged,
  });

  @override
  State<TransactionsPage> createState() => TransactionsPageState();
}

class TransactionsPageState extends State<TransactionsPage> {
  final LedgerRepository _repo = LedgerRepository.instance;
  final Set<int> _pendingDeletions = {};

  List<TransactionWithCategory> _transactions = const [];
  MonthlySummary _summary = MonthlySummary.empty;
  List<Category> _allCategories = const [];

  String? _filterType; // null = 全部
  int? _filterCategoryId; // null = 全部分类
  bool _loading = true;
  bool _loadFailed = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant TransactionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.year != widget.year || oldWidget.month != widget.month) {
      reload();
    }
  }

  Future<List<Category>> _loadCategories() async {
    if (_allCategories.isNotEmpty) return _allCategories;
    final (expense, income) = await (
      _repo.categoriesOfType('expense'),
      _repo.categoriesOfType('income'),
    ).wait;
    return [...expense, ...income];
  }

  Future<void> reload() async {
    final request = ++_requestId;
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final (transactions, summary, categories) = await (
        _repo.queryTransactions(
          year: widget.year,
          month: widget.month,
          type: _filterType,
          categoryId: _filterCategoryId,
        ),
        _repo.monthlySummary(widget.year, widget.month),
        _loadCategories(),
      ).wait;
      if (!mounted || request != _requestId) return;
      setState(() {
        _transactions = transactions;
        _summary = summary;
        _allCategories = categories;
        _loading = false;
      });
    } catch (error) {
      debugPrint('读取账单失败: $error');
      if (!mounted || request != _requestId) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _openEdit(TransactionRecord record) async {
    final saved = await Navigator.of(context)
        .push<bool>(slideUpRoute(AddEditTransactionPage(initial: record)));
    if (saved == true && mounted) widget.onLedgerChanged();
  }

  Future<void> _delete(TransactionRecord record) async {
    if (!_pendingDeletions.add(record.id)) return;
    try {
      if (!await confirmDeleteTransaction(context) || !mounted) return;
      await _repo.deleteTransaction(record.id);
      if (mounted) widget.onLedgerChanged();
    } catch (error) {
      debugPrint('删除账单失败: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('删除失败，账单未移除，请重试')));
    } finally {
      _pendingDeletions.remove(record.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MonthSwitcher(
          year: widget.year,
          month: widget.month,
          onChanged: widget.onMonthChanged,
        ),
        if (!_loading && !_loadFailed) _SummaryCard(summary: _summary),
        _buildFilterBar(),
        Expanded(child: _buildList()),
      ],
    );
  }

  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: SegmentedButton<String?>(
              segments: const [
                ButtonSegment(value: null, label: Text('全部')),
                ButtonSegment(value: 'expense', label: Text('支出')),
                ButtonSegment(value: 'income', label: Text('收入')),
              ],
              selected: {_filterType},
              onSelectionChanged: (selection) {
                setState(() => _filterType = selection.first);
                reload();
              },
              showSelectedIcon: false,
            ),
          ),
          const SizedBox(width: 12),
          DropdownButton<int?>(
            value: _filterCategoryId,
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('全部分类')),
              ..._allCategories.map(
                (c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
              ),
            ],
            onChanged: (value) {
              setState(() => _filterCategoryId = value);
              reload();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadFailed) {
      return LedgerLoadError(message: '无法读取账单，请重试。', onRetry: reload);
    }
    if (_transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long,
              size: 56,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              '本月暂无账单，点击右下角 + 记一笔',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    final groups = _buildGroups();
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        return _buildGroup(group);
      },
    );
  }

  Widget _buildGroup(_DateGroup group) {
    var expense = 0;
    var income = 0;
    for (final item in group.items) {
      if (item.transaction.type == 'expense') {
        expense += item.transaction.amountCents;
      } else {
        income += item.transaction.amountCents;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text(
                DateUtil.groupHeader(group.date),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Spacer(),
              Text(
                '支 ¥${Money.centsToYuan(expense)} · 收 ¥${Money.centsToYuan(income)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        ...group.items.map(_buildItem),
      ],
    );
  }

  Widget _buildItem(TransactionWithCategory item) {
    final t = item.transaction;
    final color = Color(item.category.color);
    final amountColor = t.type == 'expense'
        ? Colors.red.shade600
        : Colors.teal.shade600;

    return Dismissible(
      key: ValueKey(t.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        // 仅在写入成功后通过刷新移除该行；取消或失败时复位滑动。
        await _delete(t);
        return false;
      },
      background: Container(
        color: Colors.red.shade400,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: PressableScale(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(
              categoryIcon(item.category.icon),
              color: color,
              size: 20,
            ),
          ),
          title: Text(item.category.name),
          subtitle: t.note.isEmpty ? null : Text(t.note),
          trailing: Text(
            Money.signed(t.amountCents, t.type),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: amountColor,
            ),
          ),
          onTap: () => _openEdit(t),
          onLongPress: () => _delete(t),
        ),
      ),
    );
  }

  List<_DateGroup> _buildGroups() {
    final groups = <_DateGroup>[];
    for (final item in _transactions) {
      final date = item.transaction.occurredAt;
      if (groups.isEmpty || groups.last.date != date) {
        groups.add(_DateGroup(date: date));
      }
      groups.last.items.add(item);
    }
    return groups;
  }
}

class _DateGroup {
  final String date;
  final List<TransactionWithCategory> items = [];

  _DateGroup({required this.date});
}

class _SummaryCard extends StatelessWidget {
  final MonthlySummary summary;

  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primaryContainer, scheme.secondaryContainer],
        ),
      ),
      child: Row(
        children: [
          _SummaryItem(
            label: '总支出',
            value: Money.centsToYuan(summary.expenseCents),
            color: Colors.red.shade600,
          ),
          _SummaryItem(
            label: '总收入',
            value: Money.centsToYuan(summary.incomeCents),
            color: Colors.teal.shade600,
          ),
          _SummaryItem(
            label: '结余',
            value: Money.centsToYuan(summary.balanceCents),
            color: summary.balanceCents < 0
                ? Colors.red.shade600
                : Colors.teal.shade700,
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: Motion.quick,
            switchInCurve: Motion.easeOut,
            switchOutCurve: Motion.easeOut,
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: Text(
              value,
              key: ValueKey(value),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
