import 'package:flutter/foundation.dart';

/// Kênh báo "dữ liệu giao dịch / ngân sách / chờ phân loại đã thay đổi".
/// Ai ghi DB thì gọi hàm notify tương ứng; provider nào phụ thuộc dữ liệu đó
/// thì lắng nghe và tải lại. Giữ các provider độc lập với nhau.
class DataChanges extends ChangeNotifier {
  int _transactionsVersion = 0;
  int _budgetsVersion = 0;
  int _pendingVersion = 0;

  int get transactionsVersion => _transactionsVersion;
  int get budgetsVersion => _budgetsVersion;
  int get pendingVersion => _pendingVersion;

  void transactionsChanged() {
    _transactionsVersion++;
    notifyListeners();
  }

  void budgetsChanged() {
    _budgetsVersion++;
    notifyListeners();
  }

  void pendingChanged() {
    _pendingVersion++;
    notifyListeners();
  }
}
