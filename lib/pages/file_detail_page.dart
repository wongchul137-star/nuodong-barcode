import 'dart:io';
import 'package:flutter/material.dart';
import '../models/scan_item.dart';
import '../services/export_service.dart';
import '../services/local_storage_service.dart';
import 'scanner_page.dart';

class FileDetailPage extends StatefulWidget {
  final File file;
  const FileDetailPage({super.key, required this.file});

  @override
  State<FileDetailPage> createState() => _FileDetailPageState();
}

class _FileDetailPageState extends State<FileDetailPage> {
  List<ScanItem> _items = [];
  bool _loading = true;

  String get _fileName => widget.file.uri.pathSegments.last;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final items = await LocalStorageService.readScanItems(widget.file);
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _startScan() async {
    final newItems = await Navigator.push<List<ScanItem>>(
      context,
      MaterialPageRoute(
        builder: (_) => ScannerPage(startIndex: _items.length + 1),
      ),
    );
    if (newItems != null && newItems.isNotEmpty) {
      setState(() {
        _items.addAll(newItems);
      });
      await LocalStorageService.saveScanItems(widget.file, _items);
    }
  }

  Future<void> _editNote(int idx) async {
    final item = _items[idx];
    final controller = TextEditingController(text: item.note);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('编辑备注 (序号 ${item.index})'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: '备注信息',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (updated != null) {
      setState(() => _items[idx].note = updated);
      await LocalStorageService.saveScanItems(widget.file, _items);
    }
  }

  Future<void> _deleteItem(int idx) async {
    setState(() => _items.removeAt(idx));
    await LocalStorageService.saveScanItems(widget.file, _items);
  }

  void _showExportSheet() {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前没有可导出的扫码数据')),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.table_chart, color: Colors.green),
              title: const Text('导出为 Excel (.xlsx)'),
              onTap: () {
                Navigator.pop(ctx);
                ExportService.exportToExcel(_fileName, _items);
              },
            ),
            ListTile(
              leading: const Icon(Icons.description, color: Colors.blue),
              title: const Text('导出为 CSV (.csv)'),
              onTap: () {
                Navigator.pop(ctx);
                ExportService.exportToCsv(_fileName, _items);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_fileName.replaceAll('.json', '')),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: '导出数据',
            onPressed: _showExportSheet,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(
                  child: Text(
                    '暂无扫码记录\n点击右下角按钮开始扫码',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                )
              : ListView.separated(
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, idx) {
                    final item = _items[idx];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text('${item.index}'),
                      ),
                      title: Text(
                        item.barcode,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '时间: ${item.timestamp}\n备注: ${item.note.isEmpty ? "无" : item.note}',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, size: 20),
                            onPressed: () => _editNote(idx),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, size: 20, color: Colors.redAccent),
                            onPressed: () => _deleteItem(idx),
                          ),
                        ],
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startScan,
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('开始扫码'),
      ),
    );
  }
}
