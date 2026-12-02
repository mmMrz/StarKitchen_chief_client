import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../logger.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'order_history_page.dart';

/// 个人中心：厨师名片、星星分、累计完成单数、设置入口。
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.session});

  final Session session;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ApiClient _api = widget.session.api;
  int _doneCount = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadStats();
    // 页面常驻在 IndexedStack 里，靠轮询保证「累计完成」跟得上新完成的单。
    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (chefAppActive) _loadStats();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      final orders = await _api.orders(status: 'done');
      if (!mounted) return;
      setState(() => _doneCount = orders.length);
    } catch (e, stackTrace) {
      logError('完成单数加载失败', e, stackTrace);
    }
  }

  Future<void> _refresh() async {
    await Future.wait([widget.session.refresh(), _loadStats()]);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.session,
      builder: (context, _) => RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _card(),
                  const SizedBox(height: 14),
                  _scoreCard(),
                  const SizedBox(height: 14),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.tealSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.receipt_long_rounded,
                              size: 18,
                              color: AppColors.teal,
                            ),
                          ),
                          title: const Text(
                            '订单记录',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: const Text(
                            '所有单子都在，含待接与已取消',
                            style: TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OrderHistoryPage(api: _api),
                            ),
                          ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        ListTile(
                          leading: const Icon(
                            Icons.settings_outlined,
                            color: AppColors.ink,
                          ),
                          title: const Text('设置'),
                          subtitle: const Text('暂时没什么好设置的'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('暂时没啥可设置的，先这样')),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        const ListTile(
                          leading: Icon(
                            Icons.kitchen_outlined,
                            color: AppColors.ink,
                          ),
                          title: Text('关于'),
                          subtitle: Text('星厨房厨师'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card() {
    final name = widget.session.account?.name ?? '张燕枭';
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2ED3B0), Color(0xFF0A8E76)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              name.isEmpty ? '厨' : name.substring(0, 1),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mist,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '掌勺的',
                    style: TextStyle(
                      color: AppColors.teal,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '我的星星分',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${widget.session.stars}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 46,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 6, bottom: 6),
                child: Icon(Icons.star_rounded, color: AppColors.sun, size: 24),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _stat('累计完成', '$_doneCount 单'),
              Container(
                width: 1,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 18),
                color: Colors.white24,
              ),
              _stat('进账规则', '每单 = 订单星数'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
