// 厨师端 API 客户端与数据模型。
//
// BASE_URL 通过 --dart-define=BASE_URL=http://192.168.1.10:8000 覆盖；
// 手机和电脑需在同一局域网，且地址指向运行服务端的电脑。
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'logger.dart';

class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class Account {
  Account({
    required this.id,
    required this.role,
    required this.name,
    required this.stars,
  });

  final int id;
  final String role;
  final String name;
  final int stars;

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'] as int,
    role: json['role'] as String,
    name: json['name'] as String,
    stars: json['stars'] as int,
  );
}

class Dish {
  Dish({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.priceStars,
    required this.available,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String imageUrl;
  final int priceStars;
  final bool available;
  final String createdAt;

  factory Dish.fromJson(Map<String, dynamic> json) => Dish(
    id: json['id'] as int,
    name: json['name'] as String,
    imageUrl: json['image_url'] as String,
    priceStars: json['price_stars'] as int,
    available: json['available'] as bool,
    createdAt: json['created_at'] as String,
  );
}

class OrderItem {
  OrderItem({
    required this.dishId,
    required this.name,
    required this.imageUrl,
    required this.priceStars,
    required this.qty,
    required this.subtotalStars,
  });

  final int dishId;
  final String name;
  final String imageUrl;
  final int priceStars;
  final int qty;
  final int subtotalStars;

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    dishId: json['dish_id'] as int,
    name: json['name'] as String,
    imageUrl: json['image_url'] as String,
    priceStars: json['price_stars'] as int,
    qty: json['qty'] as int,
    subtotalStars: json['subtotal_stars'] as int,
  );
}

class Order {
  Order({
    required this.id,
    required this.customerId,
    required this.createdAt,
    required this.status,
    required this.totalStars,
    required this.items,
    this.acceptedAt,
    this.doneAt,
  });

  final int id;
  final int customerId;
  final String createdAt;
  final String status;
  final int totalStars;
  final List<OrderItem> items;

  /// 接单时刻，未接单为 null。
  final String? acceptedAt;

  /// 出菜完成时刻，未完成（含已取消）为 null。
  final String? doneAt;

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'] as int,
    customerId: json['customer_id'] as int,
    createdAt: json['created_at'] as String,
    status: json['status'] as String,
    totalStars: json['total_stars'] as int,
    items: (json['items'] as List)
        .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    acceptedAt: json['accepted_at'] as String?,
    doneAt: json['done_at'] as String?,
  );
}

class StarRequest {
  StarRequest({
    required this.id,
    required this.accountId,
    required this.amount,
    required this.status,
    required this.createdAt,
    required this.decidedAt,
  });

  final int id;
  final int accountId;
  final int amount;
  final String status;
  final String createdAt;
  final String? decidedAt;

  factory StarRequest.fromJson(Map<String, dynamic> json) => StarRequest(
    id: json['id'] as int,
    accountId: json['account_id'] as int,
    amount: json['amount'] as int,
    status: json['status'] as String,
    createdAt: json['created_at'] as String,
    decidedAt: json['decided_at'] as String?,
  );
}

class ApiClient {
  ApiClient({String? baseUrl})
    : base =
          (baseUrl ??
                  const String.fromEnvironment(
                    'BASE_URL',
                    defaultValue: 'http://localhost:8000',
                  ))
              .replaceAll(RegExp(r'/+$'), '');

  final String base;
  http.Client _client = http.Client();

  static const Duration _timeout = Duration(seconds: 10);

  /// 后端重启后，旧 keep-alive 连接会一直卡到内核超时（实测能卡几分钟）。
  /// 这里给每次请求加超时，遇到网络类异常就换一条新连接重试一次。
  Future<T> _withRetry<T>(Future<T> Function(http.Client) run) async {
    try {
      return await run(_client).timeout(_timeout);
    } catch (e) {
      if (!_isNetworkError(e)) rethrow;
      logInfo('网络异常，换连接重试一次: $e');
      _client.close();
      _client = http.Client();
      return await run(_client).timeout(_timeout);
    }
  }

  static bool _isNetworkError(Object e) =>
      e is http.ClientException || e is TimeoutException;

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$base$path')
      .replace(queryParameters: query == null || query.isEmpty ? null : query);

  Future<Account> account([String role = 'chef']) async {
    logInfo('GET /api/accounts/$role');
    final res = await _withRetry((c) => c.get(_uri('/api/accounts/$role')));
    if (res.statusCode != 200) {
      logError('GET /api/accounts/$role 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    return Account.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<List<Dish>> menu({bool availableOnly = false}) async {
    logInfo('GET /api/menu availableOnly=$availableOnly');
    final res = await _withRetry(
      (c) => c.get(
        _uri('/api/menu', {'available_only': availableOnly ? '1' : '0'}),
      ),
    );
    if (res.statusCode != 200) {
      logError('GET /api/menu 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
    logInfo('GET /api/menu 成功，${list.length} 道菜');
    return list.map((e) => Dish.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Order>> orders({String? status}) async {
    logInfo('GET /api/orders status=$status');
    final res = await _withRetry(
      (c) => c.get(
        _uri('/api/orders', status == null ? null : {'status': status}),
      ),
    );
    if (res.statusCode != 200) {
      logError('GET /api/orders 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
    logInfo('GET /api/orders 成功，${list.length} 笔订单');
    return list.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Dish> setAvailable(int dishId, bool available) async {
    logInfo('PATCH /api/dishes/$dishId available=$available');
    final res = await _withRetry(
      (c) => c.patch(
        _uri('/api/dishes/$dishId'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'available': available}),
      ),
    );
    if (res.statusCode != 200) {
      logError('PATCH /api/dishes/$dishId 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    return Dish.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<void> deleteDish(int dishId) async {
    logInfo('DELETE /api/dishes/$dishId');
    final res = await _withRetry((c) => c.delete(_uri('/api/dishes/$dishId')));
    if (res.statusCode != 204) {
      logError('DELETE /api/dishes/$dishId 失败', res.statusCode);
      throw ApiException(_message(res));
    }
  }

  Future<Dish> addDish({
    required String name,
    required int priceStars,
    required Uint8List bytes,
    required String fileName,
    required String mime,
  }) async {
    logInfo('POST /api/dishes name=$name price=$priceStars');
    final request = http.MultipartRequest('POST', _uri('/api/dishes'))
      ..fields['name'] = name
      ..fields['price_stars'] = '$priceStars'
      ..files.add(
        http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: fileName,
          contentType: MediaType.parse(mime),
        ),
      );
    final streamed = await _withRetry((c) => c.send(request));
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode != 201) {
      logError('POST /api/dishes 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    final dish = Dish.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
    logInfo('POST /api/dishes 成功，菜品 #${dish.id}');
    return dish;
  }

  Future<Order> setOrderStatus(int orderId, String status) async {
    logInfo('PATCH /api/orders/$orderId/status $status');
    final res = await _withRetry(
      (c) => c.patch(
        _uri('/api/orders/$orderId/status'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'status': status}),
      ),
    );
    if (res.statusCode != 200) {
      logError('PATCH /api/orders/$orderId/status 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    return Order.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<List<StarRequest>> starRequests({String? status}) async {
    logInfo('GET /api/star-requests status=$status');
    final res = await _withRetry(
      (c) => c.get(
        _uri('/api/star-requests', {'role': 'chef', 'status': ?status}),
      ),
    );
    if (res.statusCode != 200) {
      logError('GET /api/star-requests 失败', res.statusCode);
      throw ApiException(_message(res));
    }
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
    return list
        .map((e) => StarRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<StarRequest> decideStarRequest(int requestId, bool approve) async {
    logInfo('POST /api/star-requests/$requestId/decision approve=$approve');
    final res = await _withRetry(
      (c) => c.post(
        _uri('/api/star-requests/$requestId/decision'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'action': approve ? 'approve' : 'reject'}),
      ),
    );
    if (res.statusCode != 200) {
      logError(
        'POST /api/star-requests/$requestId/decision 失败',
        res.statusCode,
      );
      throw ApiException(_message(res));
    }
    return StarRequest.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
    );
  }

  String imageUrl(String path) => '$base$path';

  String _message(http.Response res) {
    try {
      final body =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return body['detail']?.toString() ?? '请求失败（${res.statusCode}）';
    } catch (_) {
      return '请求失败（${res.statusCode}）';
    }
  }
}
