import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dao/ledger_repository.dart';
import '../models/summary.dart';
import '../utils/icons.dart';
import '../utils/money.dart';
import '../utils/motion.dart';
import 'ledger_load_error.dart';
import 'month_switcher.dart';

class StatsPage extends StatefulWidget {
  final int year;
  final int month;
  final void Function(int year, int month) onMonthChanged;

  const StatsPage({
    super.key,
    required this.year,
    required this.month,
    required this.onMonthChanged,
  });

  @override
  State<StatsPage> createState() => StatsPageState();
}

class StatsPageState extends State<StatsPage> {
  final LedgerRepository _repo = LedgerRepository.instance;

  String _statsType = 'expense'; // 默认看支出
  MonthlySummary _summary = MonthlySummary.empty;
  List<CategoryAggregate> _aggregates = const [];
  bool _loading = true;
  bool _loadFailed = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant StatsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.year != widget.year || oldWidget.month != widget.month) {
      reload();
    }
  }

  Future<void> reload() async {
    final request = ++_requestId;
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final (aggregates, summary) = await (
        _repo.categoryAggregates(
          year: widget.year,
          month: widget.month,
          type: _statsType,
        ),
        _repo.monthlySummary(widget.year, widget.month),
      ).wait;
      if (!mounted || request != _requestId) return;
      setState(() {
        _aggregates = aggregates;
        _summary = summary;
        _loading = false;
      });
    } catch (error) {
      debugPrint('读取统计失败: $error');
      if (!mounted || request != _requestId) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  int get _totalCents => _aggregates.fold(0, (sum, a) => sum + a.totalCents);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        MonthSwitcher(
          year: widget.year,
          month: widget.month,
          onChanged: widget.onMonthChanged,
        ),
        _buildTypeSwitcher(),
        if (_loading)
          const SizedBox(
            height: 220,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_loadFailed)
          LedgerLoadError(message: '无法读取统计，请重试。', onRetry: reload)
        else ...[
          _buildOverview(),
          const SizedBox(height: 8),
          if (_aggregates.isEmpty)
            _buildEmpty()
          else ...[
            _buildChartCard(),
            const SizedBox(height: 8),
            _buildRanking(),
          ],
        ],
      ],
    );
  }

  Widget _buildTypeSwitcher() {
    return Center(
      child: ToggleButtons(
        isSelected: [_statsType == 'expense', _statsType == 'income'],
        onPressed: (index) {
          final type = index == 0 ? 'expense' : 'income';
          if (type == _statsType) return;
          setState(() => _statsType = type);
          reload();
        },
        children: const [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 28),
            child: Text('支出'),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 28),
            child: Text('收入'),
          ),
        ],
      ),
    );
  }

  Widget _buildOverview() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            _OverviewItem(
              label: '总支出',
              value: Money.centsToYuan(_summary.expenseCents),
            ),
            _OverviewItem(
              label: '总收入',
              value: Money.centsToYuan(_summary.incomeCents),
            ),
            _OverviewItem(
              label: '结余',
              value: Money.centsToYuan(_summary.balanceCents),
            ),
            _OverviewItem(label: '笔数', value: '${_summary.count}'),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('分类占比', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: TweenAnimationBuilder<double>(
                key: ValueKey('$_statsType-${widget.year}-${widget.month}'),
                tween: Tween(begin: 0, end: 1),
                duration: reduceMotion(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 400),
                curve: Motion.easeOut,
                builder: (context, progress, child) => PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 40,
                    sections: _buildSections(progress),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildSections(double progress) {
    return _aggregates.map((a) {
      final percent = _totalCents == 0 ? 0.0 : a.totalCents / _totalCents * 100;
      final showTitle = progress >= 0.99 && percent >= 5;
      return PieChartSectionData(
        value: a.totalCents.toDouble() * progress,
        color: Color(a.category.color),
        title: showTitle ? '${percent.toStringAsFixed(0)}%' : '',
        radius: 56,
        titleStyle: const TextStyle(
          fontSize: 12,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      );
    }).toList();
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Text(
          _statsType == 'expense' ? '本月暂无支出数据' : '本月暂无收入数据',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }

  Widget _buildRanking() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('分类排行', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ..._aggregates.map(_buildRankItem),
        ],
      ),
    );
  }

  Widget _buildRankItem(CategoryAggregate a) {
    final percent = _totalCents == 0 ? 0.0 : a.totalCents / _totalCents * 100;
    final color = Color(a.category.color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(categoryIcon(a.category.icon), color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(a.category.name)),
                    Text(
                      Money.centsToYuan(a.totalCents),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: percent / 100),
                  duration: reduceMotion(context)
                      ? Duration.zero
                      : Motion.standard,
                  curve: Motion.easeOut,
                  builder: (context, value, child) => ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 6,
                      backgroundColor: color.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${percent.toStringAsFixed(1)}% · ${a.count} 笔',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewItem extends StatelessWidget {
  final String label;
  final String value;

  const _OverviewItem({required this.label, required this.value});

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
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
