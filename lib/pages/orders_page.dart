import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../logger.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 订单页：未接单 / 进行中 / 已完成 / 已取消 四段切换。
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, required this.session});

  final Session session;

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late final ApiClient _api = widget.session.api;
  final List<Order> _orders = [];
  String _segment = 'pending';
  bool _loading = true;
  String? _error;
  int? _busyId;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    logInfo('厨师端订单页启动，后端地址: ${_api.base}');
    _load();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) {
      if (chefAppActive) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final orders = await _api.orders();
      if (!mounted) return;
      setState(() {
        _orders
          ..clear()
          ..addAll(orders);
        _error = null;
        _loading = false;
      });
    } catch (e, stackTrace) {
      if (!mounted) return;
      logError('订单加载失败', e, stackTrace);
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  List<Order> get _visible =>
      _orders.where((o) => o.status == _segment).toList();

  int _countOf(String status) =>
      _orders.where((o) => o.status == status).length;

  Future<void> _changeStatus(Order order, String next) async {
    if (_busyId != null) return;
    setState(() => _busyId = order.id);
    try {
      await _api.setOrderStatus(order.id, next);
      await _load();
      await widget.session.refresh();
      if (mounted) {
        final text = switch (next) {
          'accepted' => '接单成功，开火吧',
          'done' => '出菜完成，星星到账',
          _ => '订单已取消，星星退回去了',
        };
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(text)));
      }
    } catch (e, stackTrace) {
      logError('订单状态更新失败', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _accept(Order order) async {
    final ok = await showConfirm(
      context,
      title: '确认接单 #${order.id}？',
      message: '接单后开始出菜，客户那边会看到「进行中」。',
      confirmText: '接单',
    );
    if (ok) await _changeStatus(order, 'accepted');
  }

  Future<void> _complete(Order order) async {
    final ok = await showConfirm(
      context,
      title: '确认 #${order.id} 出好啦？',
      message: '完成后这单的 ${order.totalStars} 颗星进你账户，订单归档到已完成。',
      confirmText: '完成出菜',
    );
    if (ok) await _changeStatus(order, 'done');
  }

  Future<void> _cancel(Order order) async {
    final ok = await showConfirm(
      context,
      title: '取消 #${order.id}？',
      message: '取消后 ${order.totalStars} 颗星原额退回客户，这条订单会进「已取消」，不能恢复。',
      confirmText: '确认取消',
      danger: true,
    );
    if (ok) await _changeStatus(order, 'cancelled');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.session,
      builder: (context, _) => PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            _segments(),
            Expanded(child: _list()),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF14B394), Color(0xFF08705C)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.surface),
          boxShadow: [
            BoxShadow(
              color: AppColors.teal.withValues(alpha: 0.24),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.session.account?.name ?? '张燕枭'}，后厨交给你',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _countOf('pending') > 0
                        ? '有 ${_countOf('pending')} 单等着接，别让菜凉了'
                        : '暂时没有新单，歇会儿',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            StarPill(stars: widget.session.stars, compact: true),
          ],
        ),
      ),
    );
  }

  Widget _segments() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            backgroundColor: Colors.white,
            selectedBackgroundColor: AppColors.teal,
            selectedForegroundColor: Colors.white,
            foregroundColor: AppColors.muted,
            side: const BorderSide(color: AppColors.line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            textStyle: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          segments: [
            ButtonSegment(
              value: 'pending',
              label: Text('未接单 ${_countOf('pending')}'),
            ),
            ButtonSegment(
              value: 'accepted',
              label: Text('进行中 ${_countOf('accepted')}'),
            ),
            ButtonSegment(
              value: 'done',
              label: Text('已完成 ${_countOf('done')}'),
            ),
            ButtonSegment(
              value: 'cancelled',
              label: Text('已取消 ${_countOf('cancelled')}'),
            ),
          ],
          selected: {_segment},
          onSelectionChanged: (value) => setState(() => _segment = value.first),
        ),
      ),
    );
  }

  Widget _list() {
    if (_loading && _orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _orders.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyState(
            icon: Icons.cloud_off_rounded,
            title: '连不上厨房',
            subtitle: _error,
          ),
          FilledButton(onPressed: _load, child: const Text('再试一次')),
        ],
      );
    }
    final orders = _visible;
    return RefreshIndicator(
      onRefresh: _load,
      child: orders.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                EmptyState(
                  icon: switch (_segment) {
                    'pending' => Icons.inbox_rounded,
                    'accepted' => Icons.soup_kitchen_rounded,
                    'done' => Icons.task_alt_rounded,
                    _ => Icons.block_rounded,
                  },
                  title: switch (_segment) {
                    'pending' => '没有待接的单',
                    'accepted' => '没有正在做的菜',
                    'done' => '还没有完成的单',
                    _ => '没有取消过的单',
                  },
                  subtitle: '下拉刷新试试',
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: orders.length,
              itemBuilder: (context, index) => _orderCard(orders[index]),
            ),
    );
  }

  Widget _orderCard(Order order) {
    final busy = _busyId == order.id;
    final (label, color, bg) = switch (order.status) {
      'accepted' => ('进行中', AppColors.teal, AppColors.mist),
      'done' => ('已完成', const Color(0xFF6B7673), const Color(0xFFF0F3F2)),
      'cancelled' => ('已取消', AppColors.danger, const Color(0xFFFDECEC)),
      _ => ('未接单', AppColors.coral, AppColors.peach),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '#${order.id}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  formatFullTime(order.createdAt),
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (order.acceptedAt != null || order.doneAt != null) ...[
              const SizedBox(height: 6),
              Text(
                [
                  if (order.acceptedAt != null)
                    '接单 ${formatFullTime(order.acceptedAt!)}',
                  if (order.doneAt != null)
                    '完成 ${formatFullTime(order.doneAt!)}',
                ].join(' · '),
                style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
              ),
            ],
            const SizedBox(height: 12),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: const BoxDecoration(
                        color: AppColors.teal,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item.name,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Text(
                      '×${item.qty}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${item.subtotalStars}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: AppColors.sun,
                    ),
                  ],
                ),
              ),
            const Divider(height: 24),
            Row(
              children: [
                const Icon(Icons.star_rounded, size: 18, color: AppColors.sun),
                Text(
                  ' 共 ${order.totalStars} 颗星',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                if (order.status == 'pending') ...[
                  TextButton(
                    onPressed: busy ? null : () => _cancel(order),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                    ),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: busy ? null : () => _accept(order),
                    child: Text(busy ? '处理中…' : '接单'),
                  ),
                ] else if (order.status == 'accepted') ...[
                  TextButton(
                    onPressed: busy ? null : () => _cancel(order),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                    ),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: busy ? null : () => _complete(order),
                    child: Text(busy ? '处理中…' : '完成'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
