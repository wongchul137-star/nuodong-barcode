class ScanItem {
  int index;
  String barcode;
  String timestamp;
  String note;

  ScanItem({
    required this.index,
    required this.barcode,
    required this.timestamp,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'index': index,
        'barcode': barcode,
        'timestamp': timestamp,
        'note': note,
      };

  factory ScanItem.fromJson(Map<String, dynamic> json) => ScanItem(
        index: json['index'] as int? ?? 0,
        barcode: json['barcode'] as String? ?? '',
        timestamp: json['timestamp'] as String? ?? '',
        note: json['note'] as String? ?? '',
      );
}
