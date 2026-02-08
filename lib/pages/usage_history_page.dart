import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/usage_service.dart';

class UsageHistoryPage extends StatefulWidget {
  const UsageHistoryPage({super.key});

  @override
  State<UsageHistoryPage> createState() => _UsageHistoryPageState();
}

class _UsageHistoryPageState extends State<UsageHistoryPage> {
  final UsageService _usageService = UsageService();
  List<UsageLog> _logs = [];
  bool _isLoading = true;

  // Filter States
  String? _selectedManufacturer;
  final TextEditingController _borrowerController = TextEditingController();
  final TextEditingController _teamController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isFilterExpanded = false;

  final List<String> _manufacturers = ['전체', '아이폰', '갤럭시', '기타'];

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  @override
  void dispose() {
    _borrowerController.dispose();
    _teamController.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);

    // Ensure end date includes the full day if selected
    DateTime? adjustedEndDate;
    if (_endDate != null) {
      adjustedEndDate = DateTime(
        _endDate!.year,
        _endDate!.month,
        _endDate!.day,
        23,
        59,
        59,
      );
    }

    final logs = await _usageService.getLogs(
      manufacturer: _selectedManufacturer == '전체'
          ? null
          : _selectedManufacturer,
      borrowerName: _borrowerController.text.isEmpty
          ? null
          : _borrowerController.text,
      borrowerTeam: _teamController.text.isEmpty ? null : _teamController.text,
      startDate: _startDate,
      endDate: adjustedEndDate,
    );

    setState(() {
      _logs = logs;
      _isLoading = false;
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedManufacturer = null;
      _borrowerController.clear();
      _teamController.clear();
      _startDate = null;
      _endDate = null;
    });
    _loadLogs();
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      locale: const Locale('ko', 'KR'),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('반출입 이력')),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(8.0),
            child: ExpansionTile(
              title: const Text(
                '검색 필터',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              initiallyExpanded: _isFilterExpanded,
              onExpansionChanged: (expanded) =>
                  setState(() => _isFilterExpanded = expanded),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              decoration: const InputDecoration(
                                labelText: '제조사',
                              ),
                              value: _selectedManufacturer ?? '전체',
                              items: _manufacturers.map((m) {
                                return DropdownMenuItem(
                                  value: m,
                                  child: Text(m),
                                );
                              }).toList(),
                              onChanged: (val) =>
                                  setState(() => _selectedManufacturer = val),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextField(
                              controller: _teamController,
                              decoration: const InputDecoration(
                                labelText: '소속 팀',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _borrowerController,
                              decoration: const InputDecoration(
                                labelText: '반출자 이름',
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: InkWell(
                              onTap: _selectDateRange,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: '기간 선택',
                                  suffixIcon: Icon(Icons.calendar_today),
                                ),
                                child: Text(
                                  _startDate != null && _endDate != null
                                      ? '${DateFormat('MM/dd').format(_startDate!)} ~ ${DateFormat('MM/dd').format(_endDate!)}'
                                      : '전체 기간',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: _resetFilters,
                            child: const Text('초기화'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _loadLogs,
                            child: const Text('검색 적용'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _logs.isEmpty
                ? const Center(child: Text('조건에 맞는 이력이 없습니다.'))
                : ListView.builder(
                    itemCount: _logs.length,
                    itemBuilder: (context, index) {
                      final log = _logs[index];
                      final isCheckout = log.action == 'CHECKOUT';
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isCheckout
                              ? Colors.orange.withOpacity(0.2)
                              : Colors.green.withOpacity(0.2),
                          child: Icon(
                            isCheckout
                                ? Icons.autorenew
                                : Icons.assignment_turned_in,
                            color: isCheckout ? Colors.orange : Colors.green,
                          ),
                        ),
                        title: Text(
                          '${log.deviceName ?? 'Unknown'} (${log.assetCode ?? '-'})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.person,
                                  size: 14,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${log.borrowerName} (${log.borrowerTeam})',
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 14,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat(
                                    'yyyy-MM-dd HH:mm',
                                  ).format(log.createdAt),
                                ),
                              ],
                            ),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isCheckout ? Colors.orange : Colors.green,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isCheckout ? '반출' : '반납',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        isThreeLine: true,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
