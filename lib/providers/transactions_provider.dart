import 'package:flutter/foundation.dart' hide Category;

import '../data/transaction_repository.dart';
import '../models/category.dart';
import '../models/transaction_item.dart';
import '../utils/formatters.dart';
import '../utils/month_days.dart';
import 'data_changes.dart';

/// State của tab Giao dịch: tháng đang chọn, danh sách ngày và loại dịch vụ.
class TransactionsProvider extends ChangeNotifier {
  final TransactionRepository _repo;
  final DataChanges _changes;
  final DateTime Function() _clock;

  DateTime _month;
  List<Category> _categories = const [];
  Map<int, Category> _categoriesById = const {};
  List<DayGroup> _days = const [];
  bool _loading = false;
  bool _loaded = false;
  bool _disposed = false;
  int _seenVersion;
  int _seenCategoriesVersion;
  int _loadToken = 0;

  TransactionsProvider(this._repo, this._changes, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _month = startOfMonth((clock ?? DateTime.now)()),
      _seenVersion = _changes.transactionsVersion,
      _seenCategoriesVersion = _changes.categoriesVersion {
    _changes.addListener(_onDataChanged);
  }

  /// Ngày đầu của tháng đang chọn.
  DateTime get month => _month;
  List<Category> get categories => _categories;
  Map<int, Category> get categoriesById => _categoriesById;
  List<DayGroup> get days => _days;
  bool get loading => _loading;

  /// Đã tải xong ít nhất một lần.
  bool get loaded => _loaded;

  /// Tổng chi của tháng đang chọn.
  int get monthTotal => _days.fold(0, (sum, d) => sum + d.total);

  /// Đồng hồ dùng chung (form lấy giờ mặc định từ đây để test cố định được).
  DateTime Function() get clock => _clock;

  /// Không cho đi quá tháng hiện tại.
  bool get canGoNext => _month.isBefore(startOfMonth(_clock()));

  Category? categoryOf(TransactionItem t) => _categoriesById[t.categoryId];

  /// Tải loại dịch vụ (một lần) và giao dịch của tháng đang chọn.
  Future<void> load() async {
    final token = ++_loadToken;
    final month = _month;
    _loading = true;
    // Đã có dữ liệu thì giữ nguyên trên màn hình, chỉ dựng lại một lần khi
    // tải xong (tránh dựng cả danh sách hai lần mỗi lần tải).
    if (!_loaded) _notify();
    if (_categories.isEmpty) {
      final cats = await _repo.getCategories();
      if (_disposed) return;
      _categories = List.unmodifiable(cats);
      _categoriesById = {for (final c in cats) c.id: c};
    }
    final txs = await _repo.getByMonth(month);
    if (_disposed || token != _loadToken) return;
    _days = buildMonthDays(month, txs, now: _clock());
    _loading = false;
    _loaded = true;
    _notify();
  }

  Future<void> previousMonth() {
    _month = addMonths(_month, -1);
    return load();
  }

  Future<void> nextMonth() async {
    if (!canGoNext) return;
    _month = addMonths(_month, 1);
    return load();
  }

  Future<TransactionItem> add(TransactionItem item) async {
    final saved = await _repo.insert(item);
    await _afterWrite();
    return saved;
  }

  Future<void> update(TransactionItem item) async {
    await _repo.update(item);
    await _afterWrite();
  }

  /// Xóa giao dịch. Bỏ khỏi danh sách ngay (đồng bộ) trước khi ghi DB, để
  /// widget `Dismissible` vừa vuốt được gỡ khỏi cây ngay lập tức.
  Future<void> delete(int id) async {
    _days = [
      for (final d in _days)
        DayGroup(d.day, [
          for (final t in d.transactions)
            if (t.id != id) t,
        ]),
    ];
    _notify();
    await _repo.delete(id);
    await _afterWrite();
  }

  /// Tải lại rồi báo cho provider khác. Đánh dấu trước phiên bản mình tạo ra
  /// để không tự tải lại lần nữa khi nhận chính thông báo đó.
  Future<void> _afterWrite() async {
    await load();
    if (_disposed) return;
    _seenVersion = _changes.transactionsVersion + 1;
    _changes.transactionsChanged();
  }

  void _onDataChanged() {
    var reload = false;
    if (_changes.categoriesVersion != _seenCategoriesVersion) {
      _seenCategoriesVersion = _changes.categoriesVersion;
      _categories = const []; // load() sẽ đọc lại loại dịch vụ
      reload = true;
    }
    if (_changes.transactionsVersion != _seenVersion) {
      _seenVersion = _changes.transactionsVersion;
      reload = true;
    }
    if (reload) load();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(_onDataChanged);
    super.dispose();
  }
}
