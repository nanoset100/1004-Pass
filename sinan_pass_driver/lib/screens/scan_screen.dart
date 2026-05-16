import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../services/validation_service.dart';
import '../core/offline_cache.dart';

class ScanScreen extends StatefulWidget {
  final String busRoute;
  final String deviceId;

  const ScanScreen({super.key, required this.busRoute, required this.deviceId});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _isProcessing = false;
  late final ValidationService _validationService;
  late final OfflineCache _cache;

  @override
  void initState() {
    super.initState();
    _cache = OfflineCache();
    _cache.init().then((_) {
      _validationService = ValidationService(_cache);
      _cache.syncDailyPasses();
    });
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    _isProcessing = true;

    final result = await _validationService.validate(
      qrRaw: barcode!.rawValue!,
      busRoute: widget.busRoute,
      deviceId: widget.deviceId,
    );

    if (mounted) {
      context.push('/result', extra: result);
    }

    await Future.delayed(const Duration(seconds: 2));
    _isProcessing = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: Text('${widget.busRoute}번 · QR 스캔'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: '패스 동기화',
            onPressed: () {
              _cache.syncDailyPasses();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('패스 목록을 동기화했습니다')),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(onDetect: _onDetect),
          // 스캔 가이드 오버레이
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: const Text(
              'QR을 사각형 안에 맞춰주세요',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
