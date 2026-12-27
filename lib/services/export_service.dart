import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/scan_item.dart';

class ExportService {
  static Future<void> exportToExcel(String fileName, List<ScanItem> items) async {
    final excel = Excel.createExcel();
    final sheet = excel['扫码数据'];
    excel.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('序号'),
      TextCellValue('条码'),
      TextCellValue('时间'),
      TextCellValue('备注信息'),
    ]);

    for (final item in items) {
      sheet.appendRow([
        IntCellValue(item.index),
        TextCellValue(item.barcode),
        TextCellValue(item.timestamp),
        TextCellValue(item.note),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) return;

    final tempDir = await getTemporaryDirectory();
    final baseName = fileName.replaceAll(RegExp(r'\.json$', caseSensitive: false), '');
    final outFile = File('${tempDir.path}/$baseName.xlsx');
    await outFile.writeAsBytes(bytes);

    await Share.shareXFiles([XFile(outFile.path)], text: '导出扫码数据: $baseName.xlsx');
  }

  static Future<void> exportToCsv(String fileName, List<ScanItem> items) async {
    final rows = <List<dynamic>>[
      ['序号', '条码', '时间', '备注信息'],
      ...items.map((e) => [e.index, e.barcode, e.timestamp, e.note]),
    ];

    final csvString = const ListToCsvConverter().convert(rows);
    final bom = [0xEF, 0xBB, 0xBF];
    final bytes = [...bom, ...utf8.encode(csvString)];

    final tempDir = await getTemporaryDirectory();
    final baseName = fileName.replaceAll(RegExp(r'\.json$', caseSensitive: false), '');
    final outFile = File('${tempDir.path}/$baseName.csv');
    await outFile.writeAsBytes(bytes);

    await Share.shareXFiles([XFile(outFile.path)], text: '导出扫码数据: $baseName.csv');
  }
}
