import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../repositories/food_repository.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';

class DonationQrScreen extends StatefulWidget {
  final int donationId;
  const DonationQrScreen({super.key, required this.donationId});

  @override
  State<DonationQrScreen> createState() => _DonationQrScreenState();
}

class _DonationQrScreenState extends State<DonationQrScreen> {
  final FoodRepository _foodRepository = FoodRepository();
  Future<Map<String, dynamic>?>? _future;

  @override
  void initState() {
    super.initState();
    _future = _foodRepository.getVerification(widget.donationId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppCopy.text('donation_qr_title'))),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final verification = snapshot.data;
          if (verification == null) {
            return Center(child: Text(AppCopy.text('verification_unavailable')));
          }

          final qrToken = verification['qr_token']?.toString() ?? '';
          final otp = verification['delivery_otp']?.toString() ?? '';
          final otpVerified = (verification['otp_verified'] ?? 0) == 1;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QrImageView(
                    data: qrToken,
                    size: 220,
                  ),
                  const SizedBox(height: 16),
                  Text('${AppCopy.text('qr_token')}: $qrToken', textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text('${AppCopy.text('delivery_otp')}: $otp', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Text(AppCopy.text('verification_note'), style: const TextStyle(color: Colors.grey)),
                  if (otpVerified) ...[
                    const SizedBox(height: 12),
                    Chip(
                      label: Text(AppCopy.text('verification_success')),
                      backgroundColor: const Color(0xFFE8FFF3),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final FoodRepository _foodRepository = FoodRepository();
  bool _handling = false;

  Future<void> _handleToken(String qrToken) async {
    if (_handling) return;
    _handling = true;
    try {
      final result = await _foodRepository.verifyQrToken(qrToken);
      if (!mounted) return;
      final donationId = result['donation_id'];
      final otpVerified = (result['otp_verified'] ?? 0) == 1;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppCopy.text('qr_verified')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${AppCopy.text('donation')}: $donationId'),
              Text('${AppCopy.text('delivery_otp')}: ${result['delivery_otp'] ?? ''}'),
              Text('${AppCopy.text('donation_status')}: ${otpVerified ? AppCopy.text('verification_success') : AppCopy.text('verification_failed')}'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(AppCopy.text('close'))),
          ],
        ),
      );
      Navigator.pop(context, result);
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
    } finally {
      _handling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppCopy.text('scan_qr_title'))),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (capture.barcodes.isEmpty) return;
              final barcode = capture.barcodes.first;
              final value = barcode.rawValue;
              if (value != null && value.isNotEmpty) {
                _handleToken(value);
              }
            },
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                AppCopy.text('scan_to_verify'),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
