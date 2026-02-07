import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/device_service.dart';
import '../services/usage_service.dart';

class DeviceActionDialogs {
  static final DeviceService _deviceService = DeviceService();
  static final UsageService _usageService = UsageService();

  static Future<void> showProcessDialog(
    BuildContext context,
    Device device,
    VoidCallback onComplete,
  ) async {
    if (device.status == 'AVAILABLE') {
      await showCheckoutDialog(context, device, onComplete);
    } else if (device.status == 'CHECKED_OUT' || device.status == 'OVERDUE') {
      await showReturnDialog(context, device, onComplete);
    }
  }

  static Future<void> showCheckoutDialog(
    BuildContext context,
    Device device,
    VoidCallback onComplete,
  ) async {
    final nameController = TextEditingController();
    final teamController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('${device.modelName} 반출'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: '반출자 이름',
                  hintText: '이름을 입력하세요',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: teamController,
                decoration: const InputDecoration(
                  labelText: '소속 팀',
                  hintText: '팀명을 입력하세요',
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '반납 예정일',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() => selectedDate = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        DateFormat('yyyy년 MM월 dd일').format(selectedDate),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isEmpty ||
                    teamController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('이름과 팀명을 모두 입력해주세요.')),
                  );
                  return;
                }
                Navigator.pop(context);

                await _usageService.addLog(
                  deviceId: device.id,
                  borrowerName: nameController.text,
                  borrowerTeam: teamController.text,
                  action: 'CHECKOUT',
                  expectedReturnAt: selectedDate,
                );
                await _deviceService.updateDeviceStatus(
                  device.id,
                  'CHECKED_OUT',
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('반출 처리가 완료되었습니다.')),
                  );
                  onComplete();
                }
              },
              child: const Text('반출 확정'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> showReturnDialog(
    BuildContext context,
    Device device,
    VoidCallback onComplete,
  ) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('${device.modelName} 반납'),
        content: Text(
          '현재 상태: ${device.status == 'OVERDUE' ? '연체' : '반출'}\n반납 처리하시겠습니까?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);

              final logs = await _usageService.getLogs(deviceId: device.id);
              String borrowerName = 'Unknown';
              String borrowerTeam = 'Unknown';

              if (logs.isNotEmpty) {
                final lastLog = logs.first;
                if (lastLog.action == 'CHECKOUT') {
                  borrowerName = lastLog.borrowerName;
                  borrowerTeam = lastLog.borrowerTeam;
                }
              }

              await _usageService.addLog(
                deviceId: device.id,
                borrowerName: borrowerName,
                borrowerTeam: borrowerTeam,
                action: 'RETURN',
              );
              await _deviceService.updateDeviceStatus(device.id, 'AVAILABLE');

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('반납 처리가 완료되었습니다.')),
                );
                onComplete();
              }
            },
            child: const Text('반납 확정'),
          ),
        ],
      ),
    );
  }
}
