import 'package:flutter/material.dart';
import '../services/device_service.dart';
import 'device_create_page.dart';
import 'scan_page.dart';
import 'usage_history_page.dart';
import '../widgets/device_action_dialogs.dart';

class DeviceListPage extends StatefulWidget {
  const DeviceListPage({super.key});

  @override
  State<DeviceListPage> createState() => _DeviceListPageState();
}

class _DeviceListPageState extends State<DeviceListPage> {
  final DeviceService _deviceService = DeviceService();
  List<Device> _devices = [];
  bool _isLoading = true;
  String _filterStatus = 'ALL'; // ALL, AVAILABLE, CHECKED_OUT, OVERDUE
  final TextEditingController _searchController = TextEditingController();
  String _appliedSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearch() {
    setState(() {
      _appliedSearchQuery = _searchController.text.toLowerCase().trim();
    });
  }

  Future<void> _loadDevices() async {
    setState(() => _isLoading = true);
    final devices = await _deviceService.getAllDevices();
    setState(() {
      _devices = devices;
      _isLoading = false;
    });
  }

  List<Device> get _filteredDevices {
    List<Device> filtered = _devices;

    // Status filter
    if (_filterStatus != 'ALL') {
      filtered = filtered.where((d) => d.status == _filterStatus).toList();
    }

    // Keyword search
    if (_appliedSearchQuery.isNotEmpty) {
      filtered = filtered.where((d) {
        final model = d.modelName.toLowerCase();
        final manufacturer = d.manufacturer.toLowerCase();
        final assetCode = d.assetCode.toLowerCase();
        final phone = (d.phoneNumber ?? '').toLowerCase();
        return model.contains(_appliedSearchQuery) ||
            manufacturer.contains(_appliedSearchQuery) ||
            assetCode.contains(_appliedSearchQuery) ||
            phone.contains(_appliedSearchQuery);
      }).toList();
    }

    return filtered;
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'AVAILABLE':
        return '반출가능';
      case 'CHECKED_OUT':
        return '반출';
      case 'OVERDUE':
        return '연체';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'AVAILABLE':
        return Colors.green;
      case 'CHECKED_OUT':
        return const Color(0xFFFF9800); // More vibrant orange
      case 'OVERDUE':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, int> counts = {
      'ALL': _devices.length,
      'AVAILABLE': _devices.where((d) => d.status == 'AVAILABLE').length,
      'CHECKED_OUT': _devices.where((d) => d.status == 'CHECKED_OUT').length,
      'OVERDUE': _devices.where((d) => d.status == 'OVERDUE').length,
    };

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E22),
      appBar: AppBar(
        title: const Text(
          '테스트용 스마트폰 관리앱',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white70),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const UsageHistoryPage(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: Colors.white70),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ScanPage()),
              );
              _loadDevices();
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2C2C32), Color(0xFF1E1E22)],
          ),
        ),
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _handleSearch(),
                decoration: InputDecoration(
                  hintText: '기기명, 제조사, 자산코드, 전화번호 검색',
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                  prefixIcon: const Icon(Icons.search, color: Colors.white54),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white54),
                          onPressed: () {
                            _searchController.clear();
                            _handleSearch();
                          },
                        ),
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_forward,
                          color: Colors.blue,
                        ),
                        onPressed: _handleSearch,
                      ),
                    ],
                  ),
                  filled: true,
                  fillColor: const Color(0xFF333338).withOpacity(0.5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),
            // Custom Filter Cards Row
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 20.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildFilterCard('전체', 'ALL', counts['ALL']!),
                  _buildFilterCard('반출가능', 'AVAILABLE', counts['AVAILABLE']!),
                  _buildFilterCard('반출', 'CHECKED_OUT', counts['CHECKED_OUT']!),
                  _buildFilterCard('연체', 'OVERDUE', counts['OVERDUE']!),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.blue),
                    )
                  : _filteredDevices.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: _filteredDevices.length,
                      itemBuilder: (context, index) {
                        final device = _filteredDevices[index];
                        return _buildDeviceCard(device);
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildFilterCard(String label, String status, int count) {
    final isSelected = _filterStatus == status;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: GestureDetector(
          onTap: () => setState(() => _filterStatus = status),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: isSelected
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF3270A1), Color(0xFF1E4B7A)],
                    )
                  : null,
              color: isSelected ? null : const Color(0xFF333338),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontSize: 12,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  '$count',
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceCard(Device device) {
    final isCheckedOut = device.status == 'CHECKED_OUT';
    final isOverdue = device.status == 'OVERDUE';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isOverdue
            ? Colors.red.withOpacity(0.05)
            : isCheckedOut
            ? const Color(0xFF3270A1).withOpacity(0.05)
            : const Color(0xFF333338).withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOverdue
              ? Colors.red.withOpacity(0.3)
              : isCheckedOut
              ? const Color(0xFF3270A1).withOpacity(0.3)
              : Colors.white.withOpacity(0.05),
          width: isCheckedOut || isOverdue ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _getStatusColor(device.status).withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isCheckedOut || isOverdue
                ? Icons.lock_outline
                : Icons.phone_android,
            color: _getStatusColor(device.status),
          ),
        ),
        title: Text(
          '${device.manufacturer} ${device.modelName}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            device.assetCode,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
            ),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _getStatusColor(device.status).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getStatusLabel(device.status),
                style: TextStyle(
                  color: _getStatusColor(device.status),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(
                Icons.info_outline,
                size: 20,
                color: Colors.white.withOpacity(0.4),
              ),
              onPressed: () => _showDeviceDetailDialog(device),
            ),
          ],
        ),
        onTap: () {
          DeviceActionDialogs.showProcessDialog(
            context,
            device,
            () => _loadDevices(),
          );
        },
      ),
    );
  }

  void _showDeviceDetailDialog(Device device) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('기기 상세 정보'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('제조사', device.manufacturer),
            _buildDetailRow('모델명', device.modelName),
            _buildDetailRow('자산코드', device.assetCode),
            _buildDetailRow('전화번호', device.phoneNumber ?? '미등록'),
            _buildDetailRow('시리얼번호', device.serialNumber ?? '미등록'),
            _buildDetailRow('현재상태', _getStatusLabel(device.status)),
            if (device.memo != null && device.memo!.isNotEmpty)
              _buildDetailRow('메모', device.memo!),
          ],
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: () async {
                  final confirmed = await _showDeleteConfirmationDialog();
                  if (confirmed == true && context.mounted) {
                    Navigator.pop(context); // Close detail dialog
                    await _deviceService.deleteDevice(device.id);
                    _loadDevices();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('기기가 삭제되었습니다.')),
                      );
                    }
                  }
                },
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                child: const Text('기기 삭제'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('확인'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<bool?> _showDeleteConfirmationDialog() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('기기 삭제 확인'),
        content: const Text('이 기기를 정말 삭제하시겠습니까?\n삭제된 데이터는 복구할 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('정말 삭제'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: const Color(0xFF333338).withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.unarchive_outlined,
              size: 80,
              color: Colors.white.withOpacity(0.2),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '등록된 기기가 없습니다.',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3270A1), Color(0xFF1E4B7A)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const DeviceCreatePage()),
          );
          _loadDevices();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        icon: const Icon(Icons.add_circle_outline, color: Colors.white),
        label: const Text(
          '기기 등록',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
