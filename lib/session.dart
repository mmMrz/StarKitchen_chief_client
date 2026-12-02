import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'logger.dart';

/// App 是否在前台。切到后台时各页轮询暂停，避免连接被系统掐断刷错误日志。
bool chefAppActive = true;

/// 全局会话：固定账户「张燕枭」+ 星星分，四个页面共用。
class Session extends ChangeNotifier {
  Session(this.api);

  final ApiClient api;

  Account? account;
  String? error;
  bool _refreshing = false;

  int get stars => account?.stars ?? 0;

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      account = await api.account('chef');
      error = null;
    } catch (e, stackTrace) {
      error = '$e';
      logError('账户刷新失败', e, stackTrace);
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }
}
