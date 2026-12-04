import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.instance();
  runApp(ExpenseApp(db: db));
}
