import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/bank_parser.dart';
import '../services/debug_notification_log.dart';
import '../utils/formatters.dart';

/// Màn debug (chỉ bản debug): liệt kê thông báo nhận được để người dùng copy
/// mẫu thông báo ngân hàng thật. Dữ liệu chỉ nằm trong bộ nhớ.
class DebugLogScreen extends StatelessWidget {
  const DebugLogScreen({super.key});

  Future<void> _copy(BuildContext context, String text) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(const SnackBar(content: Text('Đã copy')));
  }

  @override
  Widget build(BuildContext context) {
    final log = context.watch<DebugNotificationLog>();
    final entries = log.entries;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nhật ký thông báo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_all),
            tooltip: 'Copy tất cả',
            onPressed: entries.isEmpty
                ? null
                : () => _copy(context, log.toCopyText()),
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Xóa nhật ký',
            onPressed: entries.isEmpty ? null : log.clear,
          ),
        ],
      ),
      body: entries.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Chưa có thông báo nào.\nBật quyền "Truy cập thông báo", '
                  'giữ app mở, rồi thực hiện một giao dịch.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              itemCount: entries.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final e = entries[i];
                final bank = bankForPackage(e.packageName);
                return ListTile(
                  title: Text(e.title.isEmpty ? '(không tiêu đề)' : e.title),
                  subtitle: Text(
                    '${e.body}\n'
                    '${e.packageName}'
                    '${bank == null ? '' : ' (${bank.displayName})'}'
                    ' · ${formatTime(e.receivedAt)}',
                  ),
                  isThreeLine: true,
                  onTap: () => _copy(context, e.toCopyText()),
                );
              },
            ),
    );
  }
}
