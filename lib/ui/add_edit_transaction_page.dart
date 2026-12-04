import 'package:material_ui/material_ui.dart';

import '../data/dao/ledger_repository.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../utils/date_util.dart';
import '../utils/icons.dart';
import '../utils/money.dart';
import '../utils/motion.dart';
import 'confirm_delete_transaction.dart';
import 'ledger_load_error.dart';
import 'pressable.dart';

/// 记一笔页面：新增与编辑复用。
///
/// 传入 [initial] 表示编辑模式（预填原记录并提供删除入口）；否则为新增模式。
class AddEditTransactionPage extends StatefulWidget {
  final TransactionRecord? initial;

  const AddEditTransactionPage({super.key, this.initial});

  @override
  State<AddEditTransactionPage> createState() => _AddEditTransactionPageState();
}

class _AddEditTransactionPageState extends State<AddEditTransactionPage> {
  final LedgerRepository _repo = LedgerRepository.instance;

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _type = 'expense';
  DateTime _date = DateUtil.clampToSupportedDate(DateTime.now());
  List<Category> _categories = const [];
  int? _selectedCategoryId;
  bool _loadingCategories = true;
  bool _categoriesLoadFailed = false;
  int _categoriesRequest = 0;
  bool _saving = false;

  bool get _canSave =>
      !_saving && !_loadingCategories && !_categoriesLoadFailed;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _type = initial.type;
      _date = DateUtil.parse(initial.occurredAt);
      _amountController.text = Money.centsToYuan(initial.amountCents);
      _noteController.text = initial.note;
      _selectedCategoryId = initial.categoryId;
    }
    _loadCategories();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final request = ++_categoriesRequest;
    setState(() {
      _loadingCategories = true;
      _categoriesLoadFailed = false;
    });
    try {
      final categories = await _repo.categoriesOfType(_type);
      if (!mounted || request != _categoriesRequest) return;
      setState(() {
        _categories = categories;
        final selectedValid = categories.any(
          (c) => c.id == _selectedCategoryId,
        );
        if (!selectedValid) {
          _selectedCategoryId = categories.isEmpty ? null : categories.first.id;
        }
        _loadingCategories = false;
      });
    } catch (error) {
      debugPrint('读取分类失败: $error');
      if (!mounted || request != _categoriesRequest) return;
      setState(() {
        _loadingCategories = false;
        _categoriesLoadFailed = true;
      });
    }
  }

  void _onTypeChanged(String type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _selectedCategoryId = null;
    });
    _loadCategories();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateUtil.clampToSupportedDate(_date),
      firstDate: DateUtil.firstSupportedDate,
      lastDate: DateUtil.lastSupportedDate,
      helpText: '选择账单日期',
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final cents = Money.parseYuanToCents(_amountController.text);
    if (cents == null) {
      _showMessage('请输入大于 0、不超过 9,999,999.99 且最多两位小数的金额');
      return;
    }
    if (_selectedCategoryId == null) {
      _showMessage('请选择一个分类');
      return;
    }

    setState(() => _saving = true);
    try {
      final record = TransactionRecord(
        id: widget.initial?.id ?? 0,
        type: _type,
        amountCents: cents,
        categoryId: _selectedCategoryId!,
        occurredAt: DateUtil.format(_date),
        note: _noteController.text.trim(),
        createdAt:
            widget.initial?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
      );

      if (_isEdit) {
        await _repo.updateTransaction(record);
      } else {
        await _repo.insertTransaction(record);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('保存账单失败: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('保存失败，请重试');
    }
  }

  Future<void> _delete() async {
    final id = widget.initial?.id;
    if (id == null || _saving) return;

    setState(() => _saving = true);
    try {
      if (!await confirmDeleteTransaction(context) || !mounted) return;
      await _repo.deleteTransaction(id);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      debugPrint('删除账单失败: $error');
      if (mounted) _showMessage('删除失败，账单未移除，请重试');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      PopScope(canPop: !_saving, child: _buildScaffold());

  Widget _buildScaffold() {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? '编辑账单' : '记一笔'),
        actions: [
          if (_isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '删除',
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildTypeSwitcher(),
          const SizedBox(height: 16),
          _buildCategoryGrid(),
          const SizedBox(height: 24),
          _buildAmountField(),
          const SizedBox(height: 16),
          _buildDateTile(),
          const SizedBox(height: 16),
          _buildNoteField(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PressableScale(
            enabled: !_saving,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _canSave ? _save : null,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('保存'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeSwitcher() {
    return Center(
      child: ToggleButtons(
        isSelected: [_type == 'expense', _type == 'income'],
        onPressed: (index) => _onTypeChanged(index == 0 ? 'expense' : 'income'),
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

  Widget _buildCategoryGrid() {
    if (_loadingCategories) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_categoriesLoadFailed) {
      return LedgerLoadError(message: '无法读取分类，请重试。', onRetry: _loadCategories);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('分类', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 8,
          childAspectRatio: 0.82,
          children: _categories.map(_categoryCell).toList(),
        ),
      ],
    );
  }

  Widget _categoryCell(Category category) {
    final selected = category.id == _selectedCategoryId;
    final color = Color(category.color);
    return PressableScale(
      child: InkWell(
        onTap: () => setState(() => _selectedCategoryId = category.id),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: Motion.quick,
              curve: Motion.easeOut,
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: selected ? color : color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: AnimatedScale(
                scale: selected ? 1.08 : 1.0,
                duration: Motion.quick,
                curve: Motion.easeOut,
                child: Icon(
                  categoryIcon(category.icon),
                  color: selected ? Colors.white : color,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: selected ? color : null,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountField() {
    return TextField(
      controller: _amountController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: Theme.of(context).textTheme.headlineMedium
          ?.copyWith(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: '金额',
        prefixText: '¥ ',
        prefixStyle: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        hintText: '0.00',
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 20,
        ),
      ),
    );
  }

  Widget _buildDateTile() {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.calendar_today),
      title: const Text('日期'),
      trailing: Text(DateUtil.groupHeader(DateUtil.format(_date))),
      onTap: _pickDate,
    );
  }

  Widget _buildNoteField() {
    return TextField(
      controller: _noteController,
      maxLength: 50,
      maxLines: 2,
      decoration: const InputDecoration(
        labelText: '备注（选填）',
        border: OutlineInputBorder(),
      ),
    );
  }
}
