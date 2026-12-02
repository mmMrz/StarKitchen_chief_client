import 'package:flutter_test/flutter_test.dart';

import 'package:chef/api.dart';

void main() {
  test('Account.fromJson 解析厨师账户与星星分', () {
    final account = Account.fromJson(const {
      'id': 1,
      'role': 'chef',
      'name': '张燕枭',
      'stars': 9,
    });

    expect(account.name, '张燕枭');
    expect(account.stars, 9);
  });

  test('Order.fromJson 解析四态订单与新字段', () {
    final order = Order.fromJson(const {
      'id': 7,
      'customer_id': 2,
      'created_at': '2026-12-02T00:00:00+00:00',
      'status': 'accepted',
      'total_stars': 6,
      'items': [
        {
          'dish_id': 1,
          'name': '红烧牛肉',
          'image_url': '/uploads/seed.jpg',
          'price_stars': 3,
          'qty': 2,
          'subtotal_stars': 6,
        },
      ],
    });

    expect(order.customerId, 2);
    expect(order.status, 'accepted');
    expect(order.totalStars, 6);
    expect(order.items.single.name, '红烧牛肉');
  });

  test('StarRequest.fromJson 解析待处理申请', () {
    final request = StarRequest.fromJson(const {
      'id': 3,
      'account_id': 2,
      'amount': 1,
      'status': 'pending',
      'created_at': '2026-12-02T00:00:00+00:00',
      'decided_at': null,
    });

    expect(request.amount, 1);
    expect(request.status, 'pending');
    expect(request.decidedAt, isNull);
  });
}
