import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../logger.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 星星申请页：客户申请 1 颗，厨师同意后双方余额同步变动。
class StarRequestsPage extends StatefulWidget {
  const StarRequestsPage({super.key, required this.session});

  final Session session;

  @override
  State<StarRequestsPage> createState() => _StarRequestsPageState();
}

class _StarRequestsPageState extends State<StarRequestsPage> {
  late final ApiClient _api = widget.session.api;
  List<StarRequest> _requests = [];
  bool _loading = true;
  String? _error;
  int? _busyId;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) {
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
      final requests = await _api.starRequests();
      if (!mounted) return;
      setState(() {
        _requests = requests;
        _error = null;
        _loading = false;
      });
    } catch (e, stackTrace) {
      if (!mounted) return;
      logError('星星申请加载失败', e, stackTrace);
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  List<StarRequest> get _pending =>
      _requests.where((r) => r.status == 'pending').toList();

  List<StarRequest> get _history =>
      _requests.where((r) => r.status != 'pending').toList();

  Future<void> _decide(StarRequest request, bool approve) async {
    if (_busyId != null) return;
    setState(() => _busyId = request.id);
    try {
      await _api.decideStarRequest(request.id, approve);
      await _load();
      await widget.session.refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(approve ? '已同意，转过去 1 颗星' : '已拒绝这条申请')),
        );
      }
    } catch (e, stackTrace) {
      logError('处理星星申请失败', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _approve(StarRequest request) async {
    final stars = widget.session.stars;
    if (stars < request.amount) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('你的星星不够，先完成几单再来批')));
      return;
    }
    final ok = await showConfirm(
      context,
      title: '同意这 ${request.amount} 颗星？',
      message:
          '同意后你账户 −${request.amount} 颗，客户 +${request.amount} 颗，你还剩 ${stars - request.amount} 颗。',
      confirmText: '同意给星',
    );
    if (ok) await _decide(request, true);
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
            Expanded(child: _body()),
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
                  const Text(
                    '星星申请',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _pending.isEmpty
                        ? '暂时没人来要星星'
                        : '${_pending.length} 条申请等你点头',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  '我有',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.sun,
                      size: 20,
                    ),
                    Text(
                      '${widget.session.stars}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading && _requests.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _requests.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyState(
            icon: Icons.cloud_off_rounded,
            title: '申请列表拉不下来',
            subtitle: _error,
          ),
          FilledButton(onPressed: _load, child: const Text('再试一次')),
        ],
      );
    }
    if (_requests.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            EmptyState(
              icon: Icons.auto_awesome_rounded,
              title: '还没有人申请星星',
              subtitle: '客户点了申请，这里会响',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (_pending.isNotEmpty) ...[
            const _SectionLabel('待处理'),
            for (final request in _pending) _pendingCard(request),
            const SizedBox(height: 12),
          ],
          if (_history.isNotEmpty) ...[
            const _SectionLabel('处理记录'),
            for (final request in _history) _historyCard(request),
          ],
        ],
      ),
    );
  }

  Widget _pendingCard(StarRequest request) {
    final busy = _busyId == request.id;
    final enough = widget.session.stars >= request.amount;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.mist,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '张晶 想申请 1 颗星',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _time(request.createdAt),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.sun,
                      size: 18,
                    ),
                    Text(
                      '+${request.amount}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (!enough)
                  const Expanded(
                    child: Text(
                      '你的星星不够，先完成几单',
                      style: TextStyle(color: AppColors.danger, fontSize: 12),
                    ),
                  )
                else
                  const Spacer(),
                TextButton(
                  onPressed: busy ? null : () => _decide(request, false),
                  style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                  child: const Text('拒绝'),
                ),
                const SizedBox(width: 6),
                FilledButton(
                  onPressed: busy || !enough ? null : () => _approve(request),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  child: Text(busy ? '处理中…' : '同意'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyCard(StarRequest request) {
    final approved = request.status == 'approved';
    final (label, color, bg) = approved
        ? ('已同意', AppColors.teal, AppColors.tealSoft)
        : ('已拒绝', AppColors.danger, const Color(0xFFFCECEC));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(
                approved ? Icons.check_rounded : Icons.close_rounded,
                size: 17,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${request.amount} 颗星 · 给张晶',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '申请 ${formatFullTime(request.createdAt)}'
                    '${request.decidedAt == null ? '' : ' · 处理 ${formatFullTime(request.decidedAt!)}'}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
      ),
    );
  }

  String _time(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$mm-$dd $hh:$min';
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.muted,
        ),
      ),
    );
  }
}
