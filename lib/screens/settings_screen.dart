import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/bank_parser.dart';
import '../services/debug_notification_log.dart';
import '../services/notification_permissions.dart';
import '../services/settings_store.dart';
import 'debug_log_screen.dart';

/// Cài đặt: trạng thái quyền đọc thông báo, quyền hiện thông báo của app,
/// chọn ngân hàng, hướng dẫn tắt tối ưu pin, và (bản debug) nhật ký thông báo.
class SettingsScreen extends StatefulWidget {
  /// Hiện mục "Nhật ký thông báo". Mặc định chỉ bật ở bản debug.
  final bool showDebugLog;

  const SettingsScreen({super.key, this.showDebugLog = kDebugMode});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final AppLifecycleListener _lifecycle;
  bool? _listenerGranted;
  bool? _appNotificationsEnabled;
  late Set<String> _selectedBanks;

  NotificationPermissions get _permissions =>
      context.read<NotificationPermissions>();

  @override
  void initState() {
    super.initState();
    _selectedBanks = context.read<SettingsStore>().selectedBankIds;
    // Người dùng bật quyền trong Cài đặt hệ thống rồi quay lại: đọc lại.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final listener = await _permissions.isListenerGranted();
    final app = await _permissions.areAppNotificationsEnabled();
    if (!mounted) return;
    setState(() {
      _listenerGranted = listener;
      _appNotificationsEnabled = app;
    });
  }

  Future<void> _requestAppNotifications() async {
    await _permissions.requestAppNotifications();
    await _refresh();
  }

  Future<void> _toggleBank(String id, bool selected) async {
    final next = {..._selectedBanks};
    selected ? next.add(id) : next.remove(id);
    setState(() => _selectedBanks = next);
    await context.read<SettingsStore>().setSelectedBankIds(next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListView(
        children: [
          const _SectionTitle('Quyền'),
          _PermissionTile(
            title: 'Truy cập thông báo',
            subtitle: 'Để đọc thông báo biến động số dư của ngân hàng',
            granted: _listenerGranted,
            actionLabel: 'Mở cài đặt',
            onAction: _permissions.openListenerSettings,
          ),
          _PermissionTile(
            title: 'Hiện thông báo của app',
            subtitle: 'Để nhắc bạn phân loại khoản vừa chi',
            granted: _appNotificationsEnabled,
            actionLabel: 'Cho phép',
            onAction: _requestAppNotifications,
          ),
          const _SectionTitle('Ngân hàng của bạn'),
          for (final bank in kSupportedBanks)
            CheckboxListTile(
              title: Text(bank.displayName),
              value: _selectedBanks.contains(bank.id),
              onChanged: (v) => _toggleBank(bank.id, v ?? false),
            ),
          const _SectionTitle('Pin'),
          const ListTile(
            leading: Icon(Icons.battery_alert_outlined),
            title: Text('Nếu app không nhận được thông báo ngân hàng'),
            subtitle: Text(
              'Vào Cài đặt điện thoại → Ứng dụng → Chi tiêu → Pin, chọn '
              '"Không hạn chế" (hoặc tắt "Tối ưu hóa pin"). Một số máy '
              'Xiaomi, Oppo, Samsung cần bật thêm "Tự khởi chạy".',
            ),
          ),
          if (widget.showDebugLog) ...[
            const _SectionTitle('Debug'),
            ListTile(
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Nhật ký thông báo'),
              subtitle: const Text('Ghi thông báo nhận được để lấy mẫu'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                final log = context.read<DebugNotificationLog>();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: log,
                      child: const DebugLogScreen(),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool? granted;
  final String actionLabel;
  final Future<void> Function() onAction;

  const _PermissionTile({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ok = granted ?? false;
    final status = granted == null
        ? 'Đang kiểm tra…'
        : (ok ? 'Đã bật' : 'Chưa bật');
    return ListTile(
      leading: Icon(
        ok ? Icons.check_circle : Icons.error_outline,
        color: ok ? colors.primary : colors.error,
      ),
      title: Text(title),
      subtitle: Text('$status · $subtitle'),
      trailing: ok
          ? null
          : TextButton(onPressed: onAction, child: Text(actionLabel)),
    );
  }
}
