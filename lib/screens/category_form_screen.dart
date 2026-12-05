import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/transaction_repository.dart';
import '../models/category.dart';
import '../providers/budgets_provider.dart';

/// Màn tạo ngân sách riêng (loại dịch vụ tự đặt, thuộc nhóm "Khác"):
/// dòng 1 chọn icon, dòng 2 nhập tên. Bấm "Xong" thì lưu loại mới qua
/// [BudgetsProvider] và `pop` kèm [Category] để form hạn mức nhập số tiền.
class CategoryFormScreen extends StatefulWidget {
  const CategoryFormScreen({super.key});

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();

  /// Icon mặc định: icon đầu tiên không trùng loại có sẵn.
  IconData _icon = kCategoryIcons[kSeedCategoryCount];
  bool _saving = false;
  String? _takenName;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Nhập tên ngân sách';
    final taken = _takenName;
    if (taken != null && sameCategoryName(taken, name)) {
      return 'Đã có loại "$name"';
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final provider = context.read<BudgetsProvider>();
    setState(() => _saving = true);
    try {
      final category = await provider.createCategory(
        _name.text,
        _icon.codePoint,
      );
      if (mounted) Navigator.of(context).pop(category);
    } on CategoryNameTakenException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _takenName = e.name;
      });
      _formKey.currentState!.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tạo ngân sách riêng')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            // Dòng 1: chọn icon.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Biểu tượng', style: theme.textTheme.titleSmall),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 56,
              child: ListView.separated(
                key: const Key('icon_picker'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: kCategoryIcons.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final icon = kCategoryIcons[i];
                  final selected = icon == _icon;
                  return Semantics(
                    selected: selected,
                    button: true,
                    child: InkWell(
                      key: Key('icon-$i'),
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _icon = icon),
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: selected
                            ? scheme.primary
                            : scheme.surfaceContainerHighest,
                        foregroundColor: selected
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                        child: Icon(icon),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            // Dòng 2: nhập tên.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextFormField(
                key: const Key('category_name'),
                controller: _name,
                autofocus: true,
                maxLength: kCategoryNameMaxLength,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Tên ngân sách',
                  hintText: 'Ví dụ: Cà phê, Thú cưng, Học phí',
                  border: const OutlineInputBorder(),
                  prefixIcon: Icon(_icon),
                ),
                validator: _validateName,
                onFieldSubmitted: (_) => _save(),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FilledButton(
                key: const Key('category_done'),
                onPressed: _saving ? null : _save,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Xong'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
