import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/scan_item.dart';

class ScannerPage extends StatefulWidget {
  final int startIndex;
  const ScannerPage({super.key, required this.startIndex});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  double _zoomFactor = 0.0;
  bool _torchOn = false;
  bool _isProcessing = false;
  String? _lastBarcode;
  DateTime? _lastScanTime;
  Offset? _focusPoint;

  final List<ScanItem> _scannedInSession = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final code = barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;

    final now = DateTime.now();
    if (_lastBarcode == code &&
        _lastScanTime != null &&
        now.difference(_lastScanTime!).inMilliseconds < 1500) {
      return;
    }

    _isProcessing = true;
    _lastBarcode = code;
    _lastScanTime = now;

    final timeStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(now);
    final note = await _showNoteDialog(code);

    if (!mounted) return;
    if (note != null) {
      setState(() {
        _scannedInSession.add(
          ScanItem(
            index: widget.startIndex + _scannedInSession.length,
            barcode: code,
            timestamp: timeStr,
            note: note,
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已记录: $code'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
    _isProcessing = false;
  }

  Future<String?> _showNoteDialog(String barcode) async {
    final noteController = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('扫码成功'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('条码: $barcode',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: '备注信息（可选）',
                border: OutlineInputBorder(),
                hintText: '输入备注...',
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('放弃'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, noteController.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _onTapToFocus(TapDownDetails details) {
    setState(() {
      _focusPoint = details.localPosition;
    });
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() => _focusPoint = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('扫码中 (本次已扫 ${_scannedInSession.length} 条)'),
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context, _scannedInSession),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _torchOn ? Icons.flash_on : Icons.flash_off,
              color: _torchOn ? Colors.amber : Colors.white,
            ),
            tooltip: '闪光灯',
            onPressed: () async {
              await _controller.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _scannedInSession),
            child: const Text('完成', style: TextStyle(color: Colors.lightBlueAccent)),
          ),
        ],
      ),
      body: Stack(
        children: [
          GestureDetector(
            onTapDown: _onTapToFocus,
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
            ),
          ),
          Center(
            child: Container(
              width: 260,
              height: 160,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.greenAccent, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_focusPoint != null)
            Positioned(
              left: _focusPoint!.dx - 30,
              top: _focusPoint!.dy - 30,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.amber, width: 2),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  const Icon(Icons.zoom_out, color: Colors.white),
                  Expanded(
                    child: Slider(
                      value: _zoomFactor,
                      min: 0.0,
                      max: 1.0,
                      activeColor: Colors.greenAccent,
                      onChanged: (value) {
                        setState(() => _zoomFactor = value);
                        _controller.setZoomScale(value);
                      },
                    ),
                  ),
                  const Icon(Icons.zoom_in, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
