import 'dart:io';
import 'package:flutter/material.dart';
import 'pages/file_detail_page.dart';
import 'services/local_storage_service.dart';

void main() {
  runApp(const NuodongBarcodeApp());
}

class NuodongBarcodeApp extends StatelessWidget {
  const NuodongBarcodeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '诺动条码(本地版)',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const FileManagerHomePage(),
    );
  }
}

class FileManagerHomePage extends StatefulWidget {
  const FileManagerHomePage({super.key});

  @override
  State<FileManagerHomePage> createState() => _FileManagerHomePageState();
}

class _FileManagerHomePageState extends State<FileManagerHomePage> {
  Directory? _rootDir;
  Directory? _currentDir;
  List<FileSystemEntity> _entities = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initRoot();
  }

  Future<void> _initRoot() async {
    final root = await LocalStorageService.getRootDirectory();
    _rootDir = root;
    _currentDir = root;
    await _refresh();
  }

  Future<void> _refresh() async {
    if (_currentDir == null) return;
    setState(() => _loading = true);
    final list = await LocalStorageService.listEntities(_currentDir!);
    if (!mounted) return;
    setState(() {
      _entities = list;
      _loading = false;
    });
  }

  bool get _isAtRoot => _currentDir?.path == _rootDir?.path;

  Future<void> _goBack() async {
    if (_currentDir == null || _isAtRoot) return;
    _currentDir = _currentDir!.parent;
    await _refresh();
  }

  Future<void> _createFolderDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建文件夹'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: '文件夹名称',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('创建'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty && _currentDir != null) {
      await LocalStorageService.createFolder(_currentDir!, name);
      await _refresh();
    }
  }

  Future<void> _createFileDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建扫码文件'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: '文件名称（如：入库单01）',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('创建'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty && _currentDir != null) {
      final file = await LocalStorageService.createDataFile(_currentDir!, name);
      await _refresh();
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => FileDetailPage(file: file)),
      ).then((_) => _refresh());
    }
  }

  Future<void> _confirmDelete(FileSystemEntity entity) async {
    final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除 "$name" 吗？此操作不可恢复。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await LocalStorageService.deleteEntity(entity);
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentTitle = _isAtRoot
        ? '根目录'
        : _currentDir?.uri.pathSegments.where((s) => s.isNotEmpty).last ?? '根目录';

    return PopScope(
      canPop: _isAtRoot,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isAtRoot) {
          _goBack();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(currentTitle),
          leading: _isAtRoot
              ? const Icon(Icons.folder_special)
              : IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _goBack,
                ),
          actions: [
            IconButton(
              icon: const Icon(Icons.create_new_folder),
              tooltip: '新建文件夹',
              onPressed: _createFolderDialog,
            ),
            IconButton(
              icon: const Icon(Icons.note_add),
              tooltip: '新建扫码文件',
              onPressed: _createFileDialog,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _entities.isEmpty
                ? const Center(
                    child: Text(
                      '当前目录为空\n点击右上角新建文件夹或扫码文件',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  )
                : ListView.separated(
                    itemCount: _entities.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, idx) {
                      final entity = _entities[idx];
                      final isDir = entity is Directory;
                      final name = entity.uri.pathSegments
                          .where((s) => s.isNotEmpty)
                          .last;
                      return ListTile(
                        leading: Icon(
                          isDir ? Icons.folder : Icons.insert_drive_file,
                          color: isDir ? Colors.amber[700] : Colors.blue,
                        ),
                        title: Text(isDir ? name : name.replaceAll('.json', '')),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.grey),
                          onPressed: () => _confirmDelete(entity),
                        ),
                        onTap: () async {
                          if (isDir) {
                            _currentDir = entity;
                            await _refresh();
                          } else if (entity is File) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => FileDetailPage(file: entity),
                              ),
                            ).then((_) => _refresh());
                          }
                        },
                      );
                    },
                  ),
      ),
    );
  }
}
