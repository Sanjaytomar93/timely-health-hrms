import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/admin/other_expense/data/endpoints/admin_other_expense_endpoints.dart';
import 'package:timelay_health/features/admin/other_expense/data/models/admin_other_expense_response.dart';
import 'package:timelay_health/features/admin/other_expense/domain/failures/admin_other_expense_failure.dart';
import 'package:timelay_health/features/admin/other_expense/presentation/models/admin_other_expense_model.dart';

class AdminOtherExpenseRemoteDataSource {
  AdminOtherExpenseRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const _getHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Cache-Control': 'no-cache, no-store, must-revalidate',
    'Pragma': 'no-cache',
    'Expires': '0',
  };

  static const _writeHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  Future<AdminOtherExpenseResponse> getOtherExpensesPage({
    int page = 1,
    int limit = 10,
    String? month,
    String? year,
  }) async {
    final url = AdminOtherExpenseEndpoints.allOtherExpenses(
      page: page,
      limit: limit,
      month: month,
      year: year,
    );

    late final http.Response response;
    try {
      response = await _client
          .get(Uri.parse(url), headers: _getHeaders)
          .timeout(const Duration(seconds: 45));
    } catch (e) {
      debugPrint('AdminOtherExpenseRemoteDataSource: GET failed [$url] -> $e');
      throw const AdminOtherExpenseFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    final body = _decodeResponse(
      url: url,
      response: response,
      fallbackError: 'Failed to load other expenses.',
    );

    return AdminOtherExpenseResponse.fromJson(body);
  }

  Future<List<AdminOtherExpenseItem>> getAllOtherExpenses({
    int page = 1,
    int limit = 100,
    String? month,
    String? year,
  }) async {
    final collected = <AdminOtherExpenseItem>[];
    var currentPage = page;
    const maxPages = 20;

    while (true) {
      final res = await getOtherExpensesPage(
        page: currentPage,
        limit: limit,
        month: month,
        year: year,
      );
      final pageItems = res.expenses
          .map(AdminOtherExpenseItem.fromApiJson)
          .toList();
      collected.addAll(pageItems);

      final hasMore = res.totalPages > 0 && currentPage < res.totalPages;
      if (!hasMore || pageItems.isEmpty || currentPage >= maxPages) {
        break;
      }
      currentPage++;
    }

    return collected;
  }

  Future<AdminOtherExpenseItem?> updateOtherExpenseStatus({
    required String id,
    required OtherExpenseStatus paymentStatus,
    Map<String, dynamic>? extraFields,
  }) async {
    final expenseId = id.trim();
    if (expenseId.isEmpty) {
      throw const AdminOtherExpenseFailure('Expense ID is missing.');
    }

    final url = AdminOtherExpenseEndpoints.updateOtherExpenseStatus(expenseId);
    final payload = <String, dynamic>{
      ...?extraFields,
      'paymentStatus': paymentStatus.label,
    };

    late final http.Response response;
    try {
      response = await _client
          .put(
            Uri.parse(url),
            headers: _writeHeaders,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint('AdminOtherExpenseRemoteDataSource: PUT failed [$url] -> $e');
      throw const AdminOtherExpenseFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return null;
      final body = _decodeResponse(
        url: url,
        response: response,
        fallbackError: 'Failed to update expense status.',
      );
      final updatedRaw =
          body['data'] ?? body['expense'] ?? body['otherExpense'];
      if (updatedRaw is Map) {
        return AdminOtherExpenseItem.fromApiJson(
          Map<String, dynamic>.from(updatedRaw),
        );
      }
      return null;
    }

    final body = _tryDecodeMap(response.body);
    debugPrint(
      'AdminOtherExpenseRemoteDataSource: PUT error [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw AdminOtherExpenseFailure(
      _extractMessage(body) ?? 'Failed to update expense status.',
    );
  }

  Future<AdminOtherExpenseItem?> addOtherExpense({
    required String employeeId,
    required String employeeName,
    required String expenseName,
    required String reason,
    required String category,
    required double amount,
    required String paymentMode,
    required DateTime dateTime,
  }) async {
    const url = AdminOtherExpenseEndpoints.addOtherExpense;
    final date =
        '${dateTime.year.toString().padLeft(4, '0')}-'
        '${dateTime.month.toString().padLeft(2, '0')}-'
        '${dateTime.day.toString().padLeft(2, '0')}';

    final payload = <String, dynamic>{
      'employeeId': employeeId.trim(),
      'employeeName': employeeName.trim(),
      'expenseName': expenseName.trim(),
      'title': expenseName.trim(),
      'reason': reason.trim(),
      'description': reason.trim(),
      'category': category.trim(),
      'amount': amount,
      'paymentMode': paymentMode.trim(),
      'date': date,
      'dateTime': dateTime.toIso8601String(),
    };

    late final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(url),
            headers: _writeHeaders,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint('AdminOtherExpenseRemoteDataSource: POST failed [$url] -> $e');
      throw const AdminOtherExpenseFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return null;
      final body = _decodeResponse(
        url: url,
        response: response,
        fallbackError: 'Failed to add expense.',
      );
      final raw = body['data'] ?? body['expense'] ?? body['otherExpense'];
      if (raw is Map) {
        return AdminOtherExpenseItem.fromApiJson(
          Map<String, dynamic>.from(raw),
        );
      }
      return null;
    }

    final body = _tryDecodeMap(response.body);
    debugPrint(
      'AdminOtherExpenseRemoteDataSource: POST error [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw AdminOtherExpenseFailure(
      _extractMessage(body) ?? 'Failed to add expense.',
    );
  }

  Future<void> deleteOtherExpense({required String id}) async {
    final expenseId = id.trim();
    if (expenseId.isEmpty) {
      throw const AdminOtherExpenseFailure('Expense ID is missing.');
    }

    final url = AdminOtherExpenseEndpoints.deleteOtherExpense(expenseId);
    late final http.Response response;
    try {
      response = await _client
          .delete(Uri.parse(url), headers: _writeHeaders)
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint(
        'AdminOtherExpenseRemoteDataSource: DELETE failed [$url] -> $e',
      );
      throw const AdminOtherExpenseFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return;
      _decodeResponse(
        url: url,
        response: response,
        fallbackError: 'Failed to delete expense.',
      );
      return;
    }

    final body = _tryDecodeMap(response.body);
    debugPrint(
      'AdminOtherExpenseRemoteDataSource: DELETE error [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw AdminOtherExpenseFailure(
      _extractMessage(body) ?? 'Failed to delete expense.',
    );
  }

  Future<List<ExpenseCategoryItem>> getAllCategories() async {
    const url = AdminOtherExpenseEndpoints.allCategories;
    late final http.Response response;
    try {
      response = await _client
          .get(Uri.parse(url), headers: _getHeaders)
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint(
        'AdminOtherExpenseRemoteDataSource: GET categories failed [$url] -> $e',
      );
      throw const AdminOtherExpenseFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    final body = _decodeResponse(
      url: url,
      response: response,
      fallbackError: 'Failed to load categories.',
    );

    final raw = body['data'] ?? body['categories'] ?? body['result'];
    if (raw is! List) return const <ExpenseCategoryItem>[];
    return raw
        .whereType<Map>()
        .map(
          (e) => ExpenseCategoryItem.fromApiJson(Map<String, dynamic>.from(e)),
        )
        .where((c) => c.name.isNotEmpty)
        .toList();
  }

  Future<ExpenseCategoryItem> addCategory({
    required String name,
    String color = '#8b5cf6',
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AdminOtherExpenseFailure('Category name is required.');
    }

    const url = AdminOtherExpenseEndpoints.addCategory;
    late final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(url),
            headers: _writeHeaders,
            body: jsonEncode({'name': trimmed, 'color': color}),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint(
        'AdminOtherExpenseRemoteDataSource: POST category failed [$url] -> $e',
      );
      throw const AdminOtherExpenseFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    final body = _decodeResponse(
      url: url,
      response: response,
      fallbackError: 'Failed to add category.',
    );

    final raw = body['data'] ?? body['category'];
    if (raw is Map) {
      return ExpenseCategoryItem.fromApiJson(Map<String, dynamic>.from(raw));
    }
    return ExpenseCategoryItem(id: '', name: trimmed, colorHex: color);
  }

  Future<ExpenseCategoryItem?> updateCategory({
    required String id,
    required String name,
  }) async {
    final cleanId = id.trim();
    final trimmed = name.trim();
    if (cleanId.isEmpty) {
      throw const AdminOtherExpenseFailure('Category ID is missing.');
    }
    if (trimmed.isEmpty) {
      throw const AdminOtherExpenseFailure('Category name is required.');
    }

    final url = AdminOtherExpenseEndpoints.updateCategory(cleanId);
    late final http.Response response;
    try {
      response = await _client
          .put(
            Uri.parse(url),
            headers: _writeHeaders,
            body: jsonEncode({'name': trimmed}),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint(
        'AdminOtherExpenseRemoteDataSource: PUT category failed [$url] -> $e',
      );
      throw const AdminOtherExpenseFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return null;
      final body = _decodeResponse(
        url: url,
        response: response,
        fallbackError: 'Failed to update category.',
      );
      final raw = body['data'] ?? body['category'];
      if (raw is Map) {
        return ExpenseCategoryItem.fromApiJson(Map<String, dynamic>.from(raw));
      }
      return null;
    }

    final body = _tryDecodeMap(response.body);
    debugPrint(
      'AdminOtherExpenseRemoteDataSource: PUT category error [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw AdminOtherExpenseFailure(
      _extractMessage(body) ?? 'Failed to update category.',
    );
  }

  Future<void> deleteCategory({required String id}) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) {
      throw const AdminOtherExpenseFailure('Category ID is missing.');
    }

    final url = AdminOtherExpenseEndpoints.deleteCategory(cleanId);
    late final http.Response response;
    try {
      response = await _client
          .delete(Uri.parse(url), headers: _writeHeaders)
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint(
        'AdminOtherExpenseRemoteDataSource: DELETE category failed [$url] -> $e',
      );
      throw const AdminOtherExpenseFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return;
      _decodeResponse(
        url: url,
        response: response,
        fallbackError: 'Failed to delete category.',
      );
      return;
    }

    final body = _tryDecodeMap(response.body);
    debugPrint(
      'AdminOtherExpenseRemoteDataSource: DELETE category error [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw AdminOtherExpenseFailure(
      _extractMessage(body) ?? 'Failed to delete category.',
    );
  }

  Map<String, dynamic> _decodeResponse({
    required String url,
    required http.Response response,
    required String fallbackError,
  }) {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      debugPrint(
        'AdminOtherExpenseRemoteDataSource: invalid JSON [$url] -> '
        '${response.statusCode}: ${response.body}',
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AdminOtherExpenseFailure(fallbackError);
      }
      throw const AdminOtherExpenseFailure(
        'Unexpected response format from server.',
      );
    }

    if (decoded is List) {
      return {'data': decoded};
    }

    if (decoded is! Map<String, dynamic>) {
      throw const AdminOtherExpenseFailure(
        'Unexpected response format from server.',
      );
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] == false) {
      debugPrint(
        'AdminOtherExpenseRemoteDataSource: request failed [$url] -> '
        '${response.statusCode}: ${response.body}',
      );
      throw AdminOtherExpenseFailure(
        _extractMessage(decoded) ?? fallbackError,
      );
    }

    return decoded;
  }

  static Map<String, dynamic> _tryDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return const <String, dynamic>{};
  }

  static String? _extractMessage(Map<String, dynamic> body) {
    final msg = body['message'] ?? body['error'] ?? body['msg'];
    if (msg is String && msg.trim().isNotEmpty) {
      return msg.trim();
    }
    return null;
  }
}
