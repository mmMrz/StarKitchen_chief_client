# AGENTS.md — 厨师端接手说明

## 技术边界

- Flutter Android + `http` + `image_picker`；UI 和状态在 `lib/main.dart`，数据模型与 API 调用在 `lib/api.dart`。
- 不做登录、订单删除、菜品删除、菜名 / 价格编辑；未要求的功能不自行扩展。
- 只通过服务端 API 读写数据，不直连数据库，不做本地菜品缓存。

## 必须保持的行为合同

1. 订单 3 秒轮询；后台刷新失败时保留上次订单，不打断当前操作。
2. 订单状态只有 `pending` 和 `done`；`done` 后不再显示可点击的完成按钮。
3. 上下架开关直接调用服务端；失败时通过 SnackBar 展示服务端错误。
4. 新增菜品必须校验：菜名非空、图片已选择、定价在 1-5；图片通过 multipart 上传。
5. 菜品列表 5 秒轮询；新增或上下架后立即刷新本地列表。
6. 图片路径是服务端返回的 `/uploads/...`，必须通过 `ApiClient.imageUrl` 拼接完整地址。

## 代码约定

- 服务端字段变更时，先更新 `lib/api.dart` 的 JSON 映射。
- 服务端地址统一走 `--dart-define=BASE_URL`，不在代码里写死 IP。
- 关键流程和错误统一走 `lib/logger.dart`，不要在业务代码里直接 `print`；`scripts/run.ps1` 会把 `flutter run` 输出落到 `logs/`。
- Android 清网流量已在 `AndroidManifest.xml` 放开（家庭局域网 HTTP 使用）；不要改成外网 HTTPS 假设。

## 验证命令

```powershell
flutter analyze
flutter test
```

当前实测：`analyze` 无问题、`test` 通过、`flutter build apk --debug` 成功；release 签名和混淆未验证。
