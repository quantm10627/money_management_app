import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../data/budget_repository.dart';
import '../data/transaction_repository.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../utils/formatters.dart';
import 'data_changes.dart';

/// State của tab Ngân sách: tháng đang chọn và các hạn mức kèm số đã chi.
/// Tự tải lại khi giao dịch hoặc ngân sách thay đổi (qua [DataChanges]).
class BudgetsProvider extends ChangeNotifier {
  final BudgetRepository repo;
  final TransactionRepository txRepo;
  final DataChanges changes;

  DateTime _month;
  List<BudgetStatus> _statuses = const [];
  List<Category> _categories = const [];
  bool _loading = false;
  bool _loaded = false;
  bool _disposed = false;
  int _loadToken = 0;
  late int _seenTransactions;
  late int _seenBudgets;
  late int _seenCategories;

  BudgetsProvider(
    this.repo,
    this.txRepo,
    this.changes, {
    DateTime Function()? clock,
  }) : _month = startOfMonth((clock ?? DateTime.now)()) {
    _seenTransactions = changes.transactionsVersion;
    _seenBudgets = changes.budgetsVersion;
    _seenCategories = changes.categoriesVersion;
    changes.addListener(_onDataChanged);
  }

  /// Ngày đầu tháng đang chọn.
  DateTime get month => _month;

  /// Khóa `YYYY-MM` của tháng đang chọn.
  String get monthKeyValue => monthKey(_month);

  List<BudgetStatus> get statuses => _statuses;
  List<Category> get categories => _categories;
  bool get loading => _loading;

  Category? categoryById(int id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Các loại chưa đặt hạn mức trong tháng đang chọn (dùng khi thêm mới).
  List<Category> get categoriesWithoutBudget {
    final used = _statuses.map((s) => s.budget.categoryId).toSet();
    return _categories.where((c) => !used.contains(c.id)).toList();
  }

  Future<void> load() async {
    final token = ++_loadToken;
    _loading = true;
    // Chỉ báo "đang tải" lần đầu; sau đó giữ dữ liệu cũ đến khi có mới.
    if (!_loaded) _notify();
    final categories = _categories.isEmpty
        ? await txRepo.getCategories()
        : _categories;
    final statuses = await repo.getStatusesForMonth(monthKeyValue);
    if (_disposed || token != _loadToken) return;
    _categories = categories;
    _statuses = statuses;
    _loading = false;
    _loaded = true;
    _notify();
  }

  Future<void> previousMonth() {
    _month = addMonths(_month, -1);
    return load();
  }

  /// Cho phép chọn tháng tương lai để lên kế hoạch.
  Future<void> nextMonth() {
    _month = addMonths(_month, 1);
    return load();
  }

  Future<Budget> save(Budget budget) async {
    final saved = await repo.upsert(budget);
    await _afterWrite();
    return saved;
  }

  Future<void> delete(int id) async {
    await repo.delete(id);
    await _afterWrite();
  }

  /// Sao chép hạn mức tháng trước sang tháng đang chọn. Trả về số đã chép.
  Future<int> copyPreviousMonth() async {
    final count = await repo.copyFromPreviousMonth(monthKeyValue);
    if (count > 0) await _afterWrite();
    return count;
  }

  /// Tạo loại dịch vụ riêng (nhóm "Khác"). Ném
  /// [CategoryNameTakenException] nếu trùng tên.
  Future<Category> createCategory(String name, int icon) async {
    final category = await txRepo.insertCategory(name, icon);
    _categories = [..._categories, category];
    _seenCategories = changes.categoriesVersion + 1;
    changes.categoriesChanged();
    _notify();
    return category;
  }

  Future<void> _afterWrite() {
    // Đánh dấu trước để listener không tải lại lần nữa.
    _seenBudgets = changes.budgetsVersion + 1;
    changes.budgetsChanged();
    return load();
  }

  void _onDataChanged() {
    if (changes.transactionsVersion == _seenTransactions &&
        changes.budgetsVersion == _seenBudgets &&
        changes.categoriesVersion == _seenCategories) {
      return;
    }
    if (changes.categoriesVersion != _seenCategories) {
      _categories = const []; // load() sẽ đọc lại loại dịch vụ
    }
    _seenTransactions = changes.transactionsVersion;
    _seenBudgets = changes.budgetsVersion;
    _seenCategories = changes.categoriesVersion;
    load();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    changes.removeListener(_onDataChanged);
    super.dispose();
  }
}
