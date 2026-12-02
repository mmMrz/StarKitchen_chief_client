import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chef/api.dart';
import 'package:chef/main.dart';

/// 假后端：只为渲染测试提供数据，不碰网络。
class _FakeApi extends ApiClient {
  _FakeApi() : super(baseUrl: 'http://localhost:8000');

  @override
  Future<Account> account([String role = 'chef']) async =>
      Account(id: 1, role: 'chef', name: '张燕枭', stars: 12);

  @override
  Future<List<Dish>> menu({bool availableOnly = false}) async => [
    Dish(
      id: 1,
      name: '红烧牛肉',
      imageUrl: '/uploads/a.jpg',
      priceStars: 3,
      available: true,
      createdAt: '2026-12-02T00:00:00+00:00',
    ),
  ];

  Order _order(int id, String status, String total) => Order(
    id: id,
    customerId: 2,
    createdAt: '2026-12-02T00:00:00+00:00',
    status: status,
    totalStars: int.parse(total),
    items: [
      OrderItem(
        dishId: 1,
        name: '红烧牛肉',
        imageUrl: '/uploads/a.jpg',
        priceStars: 3,
        qty: int.parse(total) ~/ 3,
        subtotalStars: int.parse(total),
      ),
    ],
  );

  @override
  Future<List<Order>> orders({String? status}) async => [
    _order(1, 'pending', '6'),
    _order(2, 'accepted', '3'),
    _order(3, 'done', '3'),
    _order(4, 'cancelled', '3'),
  ];

  @override
  Future<List<StarRequest>> starRequests({String? status}) async => [
    StarRequest(
      id: 1,
      accountId: 2,
      amount: 1,
      status: 'pending',
      createdAt: '2026-12-02T00:00:00+00:00',
      decidedAt: null,
    ),
  ];
}

void main() {
  testWidgets('四 Tab 能渲染、订单分段与申请卡片正常', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ChefApp(api: _FakeApi()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('张燕枭，后厨交给你'), findsOneWidget);
    expect(find.text('接单'), findsOneWidget);

    await tester.tap(find.text('进行中 1'));
    await tester.pump();
    expect(find.text('完成'), findsOneWidget);

    await tester.tap(find.text('菜品'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('菜品管理'), findsOneWidget);

    await tester.tap(find.text('星星申请'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('同意'), findsOneWidget);

    await tester.tap(find.text('我的'));
    await tester.pump();
    expect(find.text('我的星星分'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
