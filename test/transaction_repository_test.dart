import 'package:expense_app/models/category.dart';
import 'package:expense_app/data/transaction_repository.dart';
import 'package:expense_app/models/transaction_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/test_db.dart';

void main() {
  late Database db;
  late TransactionRepository repo;

  setUp(() async {
    db = await openTestDatabase();
    repo = TransactionRepository(db);
  });
  tearDown(() => db.close());

  TransactionItem tx(int amount, DateTime at, {int category = 1}) =>
      TransactionItem(amount: amount, categoryId: category, createdAt: at);

  test('getCategories trả về 6 loại seed', () async {
    final cats = await repo.getCategories();
    expect(cats, hasLength(6));
    expect(cats.first.name, 'Ăn uống');
  });

  test('thêm rồi đọc lại đủ trường', () async {
    final saved = await repo.insert(
      TransactionItem(
        amount: 150000,
        categoryId: 2,
        note: 'Grab',
        createdAt: DateTime(2025, 10, 12, 8, 30),
      ),
    );
    expect(saved.id, isNotNull);
    final read = await repo.getById(saved.id!);
    expect(read!.amount, 150000);
    expect(read.categoryId, 2);
    expect(read.note, 'Grab');
    expect(read.createdAt, DateTime(2025, 10, 12, 8, 30));
  });

  test('sửa giao dịch', () async {
    final saved = await repo.insert(tx(1000, DateTime(2025, 10, 1)));
    await repo.update(saved.copyWith(amount: 2000, categoryId: 3));
    final read = await repo.getById(saved.id!);
    expect(read!.amount, 2000);
    expect(read.categoryId, 3);
  });

  test('xóa giao dịch', () async {
    final saved = await repo.insert(tx(1000, DateTime(2025, 10, 1)));
    expect(await repo.delete(saved.id!), 1);
    expect(await repo.getById(saved.id!), isNull);
  });

  test('từ chối số tiền <= 0', () async {
    expect(() => repo.insert(tx(0, DateTime(2025))), throwsArgumentError);
    expect(() => repo.insert(tx(-5, DateTime(2025))), throwsArgumentError);
  });

  test('getByMonth chỉ lấy trong tháng, sắp theo giờ', () async {
    await repo.insert(tx(1, DateTime(2025, 9, 30, 23, 59, 59)));
    await repo.insert(tx(2, DateTime(2025, 10, 12, 20)));
    await repo.insert(tx(3, DateTime(2025, 10, 1)));
    await repo.insert(tx(4, DateTime(2025, 10, 12, 9)));
    await repo.insert(tx(5, DateTime(2025, 11, 1)));

    final list = await repo.getByMonth(DateTime(2025, 10, 20));
    expect(list.map((t) => t.amount).toList(), [3, 4, 2]);
  });

  group('insertCategory', () {
    final coffee = kCategoryIcons[6].codePoint;

    test('thêm loại tự tạo, cắt khoảng trắng, đọc lại được', () async {
      final c = await repo.insertCategory('  Cà phê  ', coffee);
      expect(c.id, 7);
      expect(c.name, 'Cà phê');
      expect(c.isCustom, isTrue);
      final all = await repo.getCategories();
      expect(all.last, c);
      expect(all.first.isCustom, isFalse);
    });

    test(
      'trùng tên (không phân biệt hoa thường, có dấu) thì báo lỗi',
      () async {
        await repo.insertCategory('Cà phê', coffee);
        expect(
          () => repo.insertCategory('CÀ PHÊ', coffee),
          throwsA(isA<CategoryNameTakenException>()),
        );
        expect(
          () => repo.insertCategory('khác', coffee),
          throwsA(isA<CategoryNameTakenException>()),
        );
      },
    );

    test('tên rỗng, quá dài hoặc icon lạ thì ArgumentError', () async {
      expect(() => repo.insertCategory('   ', coffee), throwsArgumentError);
      expect(
        () => repo.insertCategory('x' * (kCategoryNameMaxLength + 1), coffee),
        throwsArgumentError,
      );
      expect(() => repo.insertCategory('Lạ', 0x1234), throwsArgumentError);
      expect(await repo.getCategories(), hasLength(6));
    });

    test('dùng được cho giao dịch', () async {
      final c = await repo.insertCategory('Thú cưng', coffee);
      final saved = await repo.insert(
        tx(90000, DateTime(2025, 10, 1), category: c.id),
      );
      expect((await repo.getById(saved.id!))!.categoryId, c.id);
    });
  });
}
