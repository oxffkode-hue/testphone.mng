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
  List<UsageLog> _filteredLogs = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadLogs();
    _searchController.addListener(_filterLogs);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    final logs = await _usageService.getLogs();
    setState(() {
      _logs = logs;
      _filteredLogs = logs;
      _isLoading = false;
    });
  }

  void _filterLogs() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredLogs = _logs;
      } else {
        _filteredLogs = _logs.where((log) {
          return log.borrowerName.toLowerCase().contains(query) ||
              log.borrowerTeam.toLowerCase().contains(query) ||
              (log.deviceName ?? '').toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('반출입 이력')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: '검색 (이름, 팀, 기기명)',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredLogs.isEmpty
                ? const Center(child: Text('이력이 없습니다.'))
                : ListView.builder(
                    itemCount: _filteredLogs.length,
                    itemBuilder: (context, index) {
                      final log = _filteredLogs[index];
                      final isCheckout = log.action == 'CHECKOUT';
                      return ListTile(
                        leading: Icon(
                          isCheckout ? Icons.outbond : Icons.input,
                          color: isCheckout ? Colors.orange : Colors.green,
                        ),
                        title: Text(
                          '${log.deviceName ?? 'Unknown'} (${log.assetCode ?? '-'})',
                        ),
                        subtitle: Text(
                          '${log.borrowerName} (${log.borrowerTeam})\n${DateFormat('yyyy-MM-dd HH:mm').format(log.createdAt)}',
                        ),
                        trailing: Text(
                          isCheckout ? '반출' : '반납',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isCheckout ? Colors.orange : Colors.green,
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
