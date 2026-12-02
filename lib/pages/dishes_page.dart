import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../logger.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 菜品管理页：上下架、加菜、删菜（带确认）。
class DishesPage extends StatefulWidget {
  const DishesPage({super.key, required this.session});

  final Session session;

  @override
  State<DishesPage> createState() => _DishesPageState();
}

class _DishesPageState extends State<DishesPage> {
  late final ApiClient _api = widget.session.api;
  final List<Dish> _dishes = [];
  bool _loading = true;
  String? _error;
  int? _busyId;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    logInfo('厨师端菜品管理页启动，后端地址: ${_api.base}');
    _load();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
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
      final dishes = await _api.menu();
      if (!mounted) return;
      setState(() {
        _dishes
          ..clear()
          ..addAll(dishes);
        _error = null;
        _loading = false;
      });
    } catch (e, stackTrace) {
      if (!mounted) return;
      logError('菜品加载失败', e, stackTrace);
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _toggle(Dish dish, bool available) async {
    setState(() => _busyId = dish.id);
    try {
      await _api.setAvailable(dish.id, available);
      await _load();
    } catch (e, stackTrace) {
      logError('菜品上下架失败', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(Dish dish) async {
    final ok = await showConfirm(
      context,
      title: '删掉「${dish.name}」？',
      message: '删了客户端立刻看不到，购物车里的这道菜也会失效。历史订单不受影响。',
      confirmText: '删掉',
      danger: true,
    );
    if (!ok) return;
    setState(() => _busyId = dish.id);
    try {
      await _api.deleteDish(dish.id);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('「${dish.name}」删掉了')));
      }
    } catch (e, stackTrace) {
      logError('删除菜品失败', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _openAddDialog() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AddDishDialog(api: _api),
    );
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(),
          Expanded(child: _list()),
        ],
      ),
    );
  }

  Widget _header() {
    final online = _dishes.where((d) => d.available).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '菜品管理',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_dishes.length} 道菜 · $online 道在架',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: _openAddDialog,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('加道菜'),
          ),
        ],
      ),
    );
  }

  Widget _list() {
    if (_loading && _dishes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _dishes.isEmpty) {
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
    if (_dishes.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.ramen_dining_rounded,
            title: '一道菜都没有',
            subtitle: '点右上角加道菜，客户端就能看到',
          ),
        ],
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _dishes.length,
        itemBuilder: (context, index) => _dishCard(_dishes[index]),
      ),
    );
  }

  Widget _dishCard(Dish dish) {
    final busy = _busyId == dish.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                _api.imageUrl(dish.imageUrl),
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 64,
                  height: 64,
                  color: AppColors.tealSoft,
                  child: const Icon(
                    Icons.restaurant_rounded,
                    color: AppColors.teal,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dish.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: AppColors.sun,
                      ),
                      Flexible(
                        child: Text(
                          ' ${dish.priceStars} 颗星 / 份',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: dish.available
                              ? AppColors.tealSoft
                              : const Color(0xFFF0F3F2),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          dish.available ? '在架' : '已下架',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: dish.available
                                ? AppColors.teal
                                : AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Switch(
              value: dish.available,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: busy ? null : (value) => _toggle(dish, value),
            ),
            IconButton(
              onPressed: busy ? null : () => _delete(dish),
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
              color: AppColors.danger,
              tooltip: '删除菜品',
            ),
          ],
        ),
      ),
    );
  }
}

class AddDishDialog extends StatefulWidget {
  const AddDishDialog({super.key, required this.api});

  final ApiClient api;

  @override
  State<AddDishDialog> createState() => _AddDishDialogState();
}

class _AddDishDialogState extends State<AddDishDialog> {
  final TextEditingController _nameController = TextEditingController();
  Uint8List? _image;
  String _fileName = 'dish.jpg';
  String _mime = 'image/jpeg';
  int _price = 3;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _image = bytes;
      _fileName = picked.name;
      _mime = picked.mimeType ?? 'image/jpeg';
    });
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '菜名不能为空');
      return;
    }
    if (_image == null) {
      setState(() => _error = '请选择菜品图片');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.addDish(
        name: name,
        priceStars: _price,
        bytes: _image!,
        fileName: _fileName,
        mime: _mime,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e, stackTrace) {
      logError('保存菜品失败', e, stackTrace);
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('加道菜', style: TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: _image != null
                      ? Image.memory(
                          _image!,
                          width: 132,
                          height: 132,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 132,
                          height: 132,
                          color: AppColors.mist,
                          child: const Icon(
                            Icons.add_a_photo_rounded,
                            size: 32,
                            color: AppColors.teal,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: '菜名',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('定价'),
                  const Spacer(),
                  IconButton(
                    onPressed: _price <= 1
                        ? null
                        : () => setState(() => _price--),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$_price 颗星'),
                  IconButton(
                    onPressed: _price >= 5
                        ? null
                        : () => setState(() => _price++),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('取消', style: TextStyle(color: AppColors.muted)),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? '保存中…' : '保存'),
        ),
      ],
    );
  }
}
