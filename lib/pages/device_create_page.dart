import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../services/device_service.dart';
import 'device_qr_page.dart';

class DeviceCreatePage extends StatefulWidget {
  const DeviceCreatePage({super.key});

  @override
  State<DeviceCreatePage> createState() => _DeviceCreatePageState();
}

class _DeviceCreatePageState extends State<DeviceCreatePage> {
  final _formKey = GlobalKey<FormState>();
  String _selectedManufacturer = '';
  final _modelNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _serialNumberController = TextEditingController();
  final _memoController = TextEditingController();

  final DeviceService _deviceService = DeviceService();
  bool _isSaving = false;

  Future<void> _saveDevice() async {
    if (_selectedManufacturer.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('제조사를 선택해주세요.')));
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final device = await _deviceService.createDevice(
        manufacturer: _selectedManufacturer,
        modelName: _modelNameController.text,
        phoneNumber: _phoneController.text.isNotEmpty
            ? _phoneController.text
            : null,
        serialNumber: _serialNumberController.text.isNotEmpty
            ? _serialNumberController.text
            : null,
        memo: _memoController.text.isNotEmpty ? _memoController.text : null,
      );

      if (mounted) {
        // Navigate to QR Page replacing current page so back goes to list
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => DeviceQRPage(device: device)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('오류 발생: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('새 기기 등록')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '제조사 선택',
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildManufacturerOption('아이폰', Icons.apple),
                  const SizedBox(width: 8),
                  _buildManufacturerOption('갤럭시', null, isSamsung: true),
                  const SizedBox(width: 8),
                  _buildManufacturerOption('기타', Icons.devices_other),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _modelNameController,
                decoration: const InputDecoration(
                  labelText: '모델명 (예: Galaxy S24)',
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? '필수 입력입니다.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: '전화번호 (선택)'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _serialNumberController,
                decoration: const InputDecoration(labelText: '시리얼번호 (선택)'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _memoController,
                decoration: const InputDecoration(labelText: '메모 (선택)'),
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveDevice,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator()
                      : const Text('등록 및 QR 생성'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManufacturerOption(
    String label,
    dynamic iconOrEmoji, {
    bool isSamsung = false,
  }) {
    final isSelected = _selectedManufacturer == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedManufacturer = label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF3270A1).withOpacity(0.2)
                : const Color(0xFF333338).withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF3270A1)
                  : (_selectedManufacturer.isEmpty
                        ? Colors.red.withOpacity(0.3)
                        : Colors.white12),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              if (isSamsung)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C4DA2),
                    borderRadius: BorderRadius.all(Radius.elliptical(30, 20)),
                  ),
                  child: const Text(
                    'SAMSUNG',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 6,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                )
              else if (iconOrEmoji is IconData)
                Icon(
                  iconOrEmoji,
                  size: 20,
                  color: isSelected ? Colors.white : Colors.white70,
                )
              else
                Text(
                  iconOrEmoji.toString(),
                  style: const TextStyle(fontSize: 20),
                ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
