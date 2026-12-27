import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/scan_item.dart';

class LocalStorageService {
  static const String _rootFolderName = 'NuodongBarcodeRoot';

  static Future<Directory> getRootDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final rootDir = Directory('${appDir.path}/$_rootFolderName');
    if (!await rootDir.exists()) {
      await rootDir.create(recursive: true);
    }
    return rootDir;
  }

  static Future<List<FileSystemEntity>> listEntities(Directory dir) async {
    if (!await dir.exists()) return [];
    final entities = await dir.list().toList();
    final filtered = entities.where((e) {
      if (e is Directory) return true;
      if (e is File && e.path.toLowerCase().endsWith('.json')) return true;
      return false;
    }).toList();

    filtered.sort((a, b) {
      if (a is Directory && b is File) return -1;
      if (a is File && b is Directory) return 1;
      return a.path.toLowerCase().compareTo(b.path.toLowerCase());
    });
    return filtered;
  }

  static Future<Directory> createFolder(Directory parent, String name) async {
    final cleanName = name.trim();
    final newDir = Directory('${parent.path}/$cleanName');
    if (!await newDir.exists()) {
      await newDir.create(recursive: true);
    }
    return newDir;
  }

  static Future<File> createDataFile(Directory parent, String name) async {
    var cleanName = name.trim();
    if (!cleanName.toLowerCase().endsWith('.json')) {
      cleanName = '$cleanName.json';
    }
    final file = File('${parent.path}/$cleanName');
    if (!await file.exists()) {
      await file.writeAsString(jsonEncode([]));
    }
    return file;
  }

  static Future<List<ScanItem>> readScanItems(File file) async {
    if (!await file.exists()) return [];
    final content = await file.readAsString();
    if (content.trim().isEmpty) return [];
    final List<dynamic> decoded = jsonDecode(content);
    return decoded
        .map((e) => ScanItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> saveScanItems(File file, List<ScanItem> items) async {
    for (int i = 0; i < items.length; i++) {
      items[i].index = i + 1;
    }
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await file.writeAsString(encoded);
  }

  static Future<void> deleteEntity(FileSystemEntity entity) async {
    if (await entity.exists()) {
      await entity.delete(recursive: true);
    }
  }
}
