import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';

/// What is still to be paid of an invoice.
num balanceOf(Map<String, dynamic> invoice) =>
    (((asNum(invoice['amount']) ?? 0) - (asNum(invoice['paid_amount']) ?? 0)) * 100).round() / 100;

/// "Overdue" follows from the due date, so the API does not send it.
String invoiceStatusOf(Map<String, dynamic> invoice) {
  if (balanceOf(invoice) <= 0) return 'paid';
  final due = textOr(invoice['due_date'], '').split('T').first;
  if (due.isNotEmpty && due.compareTo(isoDate(DateTime.now())) < 0) return 'overdue';
  return (asNum(invoice['paid_amount']) ?? 0) > 0 ? 'partial' : 'unpaid';
}

extension FinanceApi on ApiService {
  /// Whether this person may enter invoices, payments and expenses, and not only see them.
  bool get canEditFinance => can('edit_fee_structure');

  Future<Map<String, dynamic>> getFinanceSummary({int? branchId}) async {
    return await get('/v1/finance/summary', query: {'branch_id': branchId}) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> getInvoices() async => asMaps(await get('/v1/finance/invoices'));

  Future<Map<String, dynamic>> getInvoice(int id) async => asMap(await get('/v1/finance/invoices/$id'));

  Future<Map<String, dynamic>> createInvoice(Map<String, dynamic> body) async =>
      asMap(await post('/v1/finance/invoices', body: body));

  Future<void> deleteInvoice(int id) => delete('/v1/finance/invoices/$id');

  Future<void> recordPayment(int invoiceId, {required num amount, required String paidOn}) =>
      post('/v1/finance/invoices/$invoiceId/pay', body: {'paid_amount': amount, 'paid_on': paidOn});

  Future<void> deletePayment(int id) => delete('/v1/finance/payments/$id');

  Future<List<Map<String, dynamic>>> getExpenses() async => asMaps(await get('/v1/finance/expenses'));

  Future<void> createExpense(Map<String, dynamic> body) => post('/v1/finance/expenses', body: body);

  Future<void> deleteExpense(int id) => delete('/v1/finance/expenses/$id');
}
