import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/device_service.dart';

class DeviceQRPage extends StatelessWidget {
  final Device device;

  const DeviceQRPage({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR 코드 생성')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '아래 QR 코드를 인쇄하여 기기에 부착하세요.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // QR Code
                  QrImageView(
                    data: device.assetCode,
                    version: QrVersions.auto,
                    size: 200.0,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    device.assetCode,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Text('${device.manufacturer} ${device.modelName}'),
                  if (device.phoneNumber != null) Text(device.phoneNumber!),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '실제 인쇄 크기: 4mm x 4mm (QR만 해당)',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 32),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('닫기'),
            ),
          ],
        ),
      ),
    );
  }
}
