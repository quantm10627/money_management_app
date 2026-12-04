import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'data/budget_repository.dart';
import 'data/transaction_repository.dart';
import 'providers/budgets_provider.dart';
import 'providers/data_changes.dart';
import 'providers/transactions_provider.dart';
import 'screens/budgets_screen.dart';
import 'screens/transactions_screen.dart';

class ExpenseApp extends StatelessWidget {
  final Database db;

  const ExpenseApp({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    final txRepo = TransactionRepository(db);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DataChanges()),
        ChangeNotifierProvider(
          create: (ctx) =>
              TransactionsProvider(txRepo, ctx.read<DataChanges>())..load(),
        ),
        ChangeNotifierProvider(
          create: (ctx) => BudgetsProvider(
            BudgetRepository(db),
            txRepo,
            ctx.read<DataChanges>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Chi tiêu',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeShell(),
      ),
    );
  }
}

ThemeData buildTheme() {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B7F5B)),
    useMaterial3: true,
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_index == 0 ? 'Giao dịch' : 'Ngân sách'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Cài đặt',
            onPressed: () {},
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: const [TransactionsScreen(), BudgetsScreen()],
      ),
      floatingActionButton: _index == 0
          ? FloatingActionButton(
              tooltip: 'Thêm giao dịch',
              onPressed: () => TransactionsScreen.openAddForm(context),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Giao dịch',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Ngân sách',
          ),
        ],
      ),
    );
  }
}
