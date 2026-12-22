import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobileshop_saas/core/authorization/branch_permission_shadow_provider.dart';
import 'package:mobileshop_saas/core/entitlements/entitlement_evaluator.dart';
import 'package:mobileshop_saas/core/entitlements/entitlement_provider.dart';
import 'package:mobileshop_saas/features/expenses/data/models/expense_models.dart';
import 'package:mobileshop_saas/features/expenses/data/repositories/expense_repository.dart';
import 'package:mobileshop_saas/features/expenses/presentation/providers/expense_provider.dart';

void main() {
  late _ExpenseRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _ExpenseRepository();
    container = ProviderContainer(
      overrides: [
        expenseRepositoryProvider.overrideWithValue(repository),
        entitlementEvaluatorProvider.overrideWithValue(
          EntitlementEvaluator(dataSource: _Entitlements()),
        ),
        branchAwarePermissionProvider(
          'expense.expense.create',
        ).overrideWith((ref) async => true),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('a recurring payment failure does not prevent expense reads', () async {
    repository.expense = ExpenseModel(
      id: 'saved-expense',
      tenantId: 'tenant',
      branchId: 'branch',
      title: 'Rent',
      expenseDate: container.read(expenseDateRangeProvider).to,
      amount: 100,
    );

    container.listen(expensesProvider, (_, _) {});
    expect(await container.read(expensesProvider.future), [repository.expense]);
    expect(repository.recurringAttempts, greaterThan(0));
  });

  test('saving an expense updates filters that would hide it', () async {
    container.read(expenseDateRangeProvider.notifier).state = ExpenseDateRange(
      from: DateTime(2026, 7, 1),
      to: DateTime(2026, 7, 31),
    );
    container.read(selectedExpenseCategoryProvider.notifier).state = 'other';
    container.read(selectedExpenseStatusProvider.notifier).state =
        ExpenseStatus.draft;
    container.read(selectedExpenseSourceProvider.notifier).state =
        ExpenseSource.recurring;

    container.listen(expensesProvider, (_, _) {});
    expect(await container.read(expensesProvider.future), isEmpty);

    final saved = await container
        .read(expenseControllerProvider.notifier)
        .createExpense(
          title: 'Rent',
          expenseDate: DateTime(2026, 8, 1, 15),
          amount: 100,
          categoryId: 'rent',
        );

    expect(saved, isNotNull);
    expect(container.read(expenseDateRangeProvider).to, DateTime(2026, 8, 1));
    expect(container.read(selectedExpenseCategoryProvider), isNull);
    expect(container.read(selectedExpenseStatusProvider), isNull);
    expect(container.read(selectedExpenseSourceProvider), isNull);
    expect(await container.read(expensesProvider.future), [saved]);
  });
}

class _ExpenseRepository extends Fake implements ExpenseRepository {
  ExpenseModel? expense;
  int recurringAttempts = 0;

  @override
  Future<int> generateDueRecurringDrafts() async {
    recurringAttempts++;
    throw StateError('Paying account balance is insufficient.');
  }

  @override
  Future<List<ExpenseModel>> fetchExpenses({
    DateTime? dateFrom,
    DateTime? dateTo,
    String? categoryId,
    ExpenseStatus? status,
    ExpenseSource? source,
  }) async {
    final saved = expense;
    if (saved == null ||
        (dateFrom != null && saved.expenseDate.isBefore(dateFrom)) ||
        (dateTo != null && saved.expenseDate.isAfter(dateTo)) ||
        (categoryId != null && saved.categoryId != categoryId) ||
        (status != null && saved.status != status) ||
        (source != null && saved.source != source)) {
      return [];
    }
    return [saved];
  }

  @override
  Future<ExpenseModel> createExpense({
    required String title,
    required DateTime expenseDate,
    required double amount,
    String? categoryId,
    String? categoryName,
    ExpensePaymentMode paymentMode = ExpensePaymentMode.cash,
    String? accountId,
    String? payee,
    String? notes,
    String? localReceiptPath,
    ExpenseStatus status = ExpenseStatus.confirmed,
  }) async {
    return expense = ExpenseModel(
      id: 'saved-expense',
      tenantId: 'tenant',
      branchId: 'branch',
      title: title,
      expenseDate: DateTime(
        expenseDate.year,
        expenseDate.month,
        expenseDate.day,
      ),
      amount: amount,
      categoryId: categoryId,
      status: status,
    );
  }
}

class _Entitlements implements EntitlementDataSource {
  @override
  String? get currentUserId => 'owner';

  @override
  Future<TenantEntitlementContext?> loadTenantContext(String userId) async =>
      const TenantEntitlementContext(
        tenantId: 'tenant',
        compatibilityPlanKey: 'enterprise',
      );

  @override
  Future<TenantEntitlementSnapshot> loadSnapshot(String tenantId) async =>
      const TenantEntitlementSnapshot(
        subscriptionPlanKey: 'enterprise',
        planFeatures: [
          EntitlementFeatureValue(key: 'expenses.core', enabled: true),
          EntitlementFeatureValue(key: 'expenses.recurring', enabled: true),
        ],
      );
}
