import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'logger.dart';
import 'pages/dishes_page.dart';
import 'pages/orders_page.dart';
import 'pages/profile_page.dart';
import 'pages/star_requests_page.dart';
import 'session.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initLogger();
  runApp(const ChefApp());
}

class ChefApp extends StatelessWidget {
  const ChefApp({super.key, this.api});

  final ApiClient? api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '星厨房厨师',
      debugShowCheckedModeBanner: false,
      theme: buildChefTheme(),
      home: ChefShell(api: api),
    );
  }
}

class ChefShell extends StatefulWidget {
  const ChefShell({super.key, this.api});

  final ApiClient? api;

  @override
  State<ChefShell> createState() => _ChefShellState();
}

class _ChefShellState extends State<ChefShell> with WidgetsBindingObserver {
  late final Session _session = Session(widget.api ?? ApiClient());
  int _index = 0;
  int _pendingRequests = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    logInfo('厨师端启动，后端地址: ${_session.api.base}');
    WidgetsBinding.instance.addObserver(this);
    _session.refresh();
    _refreshPending();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!chefAppActive) return;
      _session.refresh();
      _refreshPending();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (chefAppActive != active) {
      chefAppActive = active;
      logInfo('App 生命周期切换：$state，轮询${active ? '恢复' : '暂停'}');
      if (active) {
        _session.refresh();
        _refreshPending();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _session.dispose();
    super.dispose();
  }

  Future<void> _refreshPending() async {
    try {
      final pending = await _session.api.starRequests(status: 'pending');
      if (!mounted) return;
      setState(() => _pendingRequests = pending.length);
    } catch (e, stackTrace) {
      logError('待处理申请数刷新失败', e, stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: [
            OrdersPage(session: _session),
            DishesPage(session: _session),
            StarRequestsPage(session: _session),
            ProfilePage(session: _session),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) {
          setState(() => _index = value);
          _session.refresh();
          _refreshPending();
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: '订单',
          ),
          const NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu_rounded),
            label: '菜品',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _pendingRequests > 0,
              label: Text('$_pendingRequests'),
              child: const Icon(Icons.auto_awesome_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _pendingRequests > 0,
              label: Text('$_pendingRequests'),
              child: const Icon(Icons.auto_awesome),
            ),
            label: '星星申请',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: '我的',
          ),
        ],
      ),
    );
  }
}
