# 星星厨房 · 厨师端

Flutter Android APK。给做菜人使用：查看当前订单、菜品上下架、新增菜品。

## 功能

- 订单页：3 秒轮询新订单；显示菜品明细、数量、小计、总价和下单时间；可把订单标记为已完成。
- 菜品管理页：开关菜品上架 / 下架；新增菜品时填写菜名、选择图片、定价 1-5 颗星。
- 菜品数据和图片都保存在服务端，卸载 APK 不丢数据。

## 运行

```powershell
cd chef
flutter pub get
./scripts/run.ps1 -DeviceId QV770MWSMM
```

`run.ps1` 会把 `flutter run` 控制台输出写入 `logs/flutter-run-时间戳.log`。不指定设备时由 Flutter 使用默认连接设备；修改后端地址：

```powershell
./scripts/run.ps1 -DeviceId <设备ID> -BaseUrl http://192.168.5.2:8000
```

手机和运行服务端的电脑必须在同一局域网；`BASE_URL` 填电脑局域网 IP 和服务端端口。

## 构建 APK

```powershell
# 正式包
flutter build apk --release --dart-define=BASE_URL=http://192.168.5.2:8000

# 调试包
flutter build apk --debug --dart-define=BASE_URL=http://192.168.5.2:8000
```

产物在 `build/app/outputs/flutter-apk/`：正式包 `app-release.apk`，调试包 `app-debug.apk`。当前环境已成功构建调试包。

`--dart-define` 在编译期固定进 APK，打包时省略会写进默认 `localhost:8000`，手机上访问不到后端；后端电脑 IP 变化时同步替换 `192.168.5.2`。

## 运行日志

- 应用启动、订单加载、菜品加载、上下架、新增菜品、订单完成等关键流程和错误，由 `lib/logger.dart` 输出带时间戳的日志。
- `scripts/run.ps1` 通过 Tee 把控制台同时保存到 `logs/flutter-run-时间戳.log`。
- `logs/` 是运行时目录，已在 `.gitignore` 中忽略；报错分析优先看最新一份 `flutter-run-*.log`。

## 说明

- 下架菜品只是停止售卖，不删除历史订单明细。
- 当前版本不支持删除菜品、修改菜名和定价；需要时再加。
- 图片从手机相册选择，服务端限制为 JPG / PNG / WebP、最大 5MB。
- 偶发 Gradle / Flutter assemble 退出码异常时，按顺序执行：`flutter clean` → `flutter pub get` → 重新 `flutter run`。
- 应用能打开但列表报错或为空时，先确认后端已启动，且手机和电脑在同一网段、`BASE_URL` 指向 `192.168.5.2:8000`。
