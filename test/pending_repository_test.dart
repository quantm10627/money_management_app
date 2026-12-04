import 'package:expense_app/data/pending_repository.dart';
import 'package:expense_app/data/transaction_repository.dart';
import 'package:expense_app/models/pending_bank_event.dart';
import 'package:expense_app/models/transaction_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/test_db.dart';

PendingBankEvent event(String hash, DateTime at, {int amount = 150000}) =>
    PendingBankEvent(
      amount: amount,
      occurredAt: at,
      bank: 'Vietcombank',
      rawHash: hash,
    );

void main() {
  late Database db;
  late PendingRepository repo;

  setUp(() async {
    db = await openTestDatabase();
    repo = PendingRepository(db);
  });

  tearDown(() => db.close());

  test('insertIfNew trả về event có id', () async {
    final e = await repo.insertIfNew(event('h1', DateTime(2025, 10, 12, 8)));
    expect(e, isNotNull);
    expect(e!.id, isNotNull);
    expect(e.status, PendingStatus.pending);
    final loaded = await repo.getById(e.id!);
    expect(loaded!.amount, 150000);
    expect(loaded.occurredAt, DateTime(2025, 10, 12, 8));
    expect(loaded.rawHash, 'h1');
  });

  test('cùng thông báo nhận 2 lần chỉ tạo 1 event', () async {
    final first = await repo.insertIfNew(event('dup', DateTime(2025, 10, 12)));
    final second = await repo.insertIfNew(event('dup', DateTime(2025, 10, 12)));
    expect(first, isNotNull);
    expect(second, isNull);
    expect(await repo.countPending(), 1);
    final rows = await db.query('pending_bank_events');
    expect(rows, hasLength(1));
  });

  test('event đã xử lý vẫn chặn trùng', () async {
    final e = await repo.insertIfNew(event('x', DateTime(2025, 10, 12)));
    await repo.markDone(e!.id!);
    expect(await repo.insertIfNew(event('x', DateTime(2025, 10, 12))), isNull);
  });

  test('getPending mới nhất ở trên, chỉ gồm status pending', () async {
    final a = await repo.insertIfNew(event('a', DateTime(2025, 10, 12, 8)));
    final b = await repo.insertIfNew(event('b', DateTime(2025, 10, 12, 9)));
    final c = await repo.insertIfNew(event('c', DateTime(2025, 10, 12, 10)));
    final d = await repo.insertIfNew(event('d', DateTime(2025, 10, 12, 7)));
    await repo.markDone(a!.id!);
    await repo.dismiss(c!.id!);

    final pending = await repo.getPending();
    expect(pending.map((e) => e.id), [b!.id, d!.id]);
    expect(await repo.countPending(), 2);
    expect((await repo.getById(a.id!))!.status, PendingStatus.done);
    expect((await repo.getById(c.id!))!.status, PendingStatus.dismissed);
  });

  test('getById không có thì null', () async {
    expect(await repo.getById(999), isNull);
  });

  test('completeWithTransaction lưu giao dịch và đánh dấu done', () async {
    final e = await repo.insertIfNew(
      event('t', DateTime(2025, 10, 12, 8, 30), amount: 75000),
    );
    final saved = await repo.completeWithTransaction(
      e!.id!,
      TransactionItem(
        amount: 75000,
        categoryId: 1,
        createdAt: DateTime(2025, 10, 12, 8, 30),
        note: 'Cơm trưa',
      ),
    );
    expect(saved.id, isNotNull);
    expect(saved.source, TransactionSource.bankNotification);

    final txs = await TransactionRepository(db).getByMonth(DateTime(2025, 10));
    expect(txs, hasLength(1));
    expect(txs.single.amount, 75000);
    expect(txs.single.source, TransactionSource.bankNotification);
    expect(txs.single.note, 'Cơm trưa');
    expect((await repo.getById(e.id!))!.status, PendingStatus.done);
    expect(await repo.countPending(), 0);
  });

  test(
    'completeWithTransaction với event không tồn tại thì rollback',
    () async {
      await expectLater(
        repo.completeWithTransaction(
          42,
          TransactionItem(
            amount: 1000,
            categoryId: 1,
            createdAt: DateTime(2025),
          ),
        ),
        throwsStateError,
      );
      expect(await db.query('transactions'), isEmpty);
    },
  );
}
