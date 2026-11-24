import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_client.dart';
import '../../../services/commissioner_service.dart';
import '../../../services/transfer_service.dart';

class CommissionerTransfersScreen extends StatefulWidget {
  final bool pendingOnly;
  final String? transferId;

  const CommissionerTransfersScreen({
    super.key,
    this.pendingOnly = false,
    this.transferId,
  });

  @override
  State<CommissionerTransfersScreen> createState() =>
      _CommissionerTransfersScreenState();
}

class _CommissionerTransfersScreenState
    extends State<CommissionerTransfersScreen> {
  static const Color deepGreen = Color(0xFF344B3B);
  static const Color maroon = Color(0xFF7A2032);

  final TransferApiService _api = TransferApiService();
  List<Map<String, dynamic>> _transfers = [];
  bool _isLoading = true;
  String? _error;
  final Set<String> _updatingIds = {};

  @override
  void initState() {
    super.initState();
    _loadTransfers();
  }

  Future<void> _loadTransfers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final transfers = await _api.getTransfers();
      if (!mounted) return;
      setState(() {
        _transfers = transfers.where((transfer) {
          final id = transfer['id']?.toString();
          final status = transfer['status']?.toString().toUpperCase();
          if (widget.transferId != null) return id == widget.transferId;
          if (widget.pendingOnly) {
            return status == 'PENDING' || status == 'APPROVED';
          }
          return true;
        }).toList();
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _decideTransfer(
    Map<String, dynamic> transfer, {
    required String status,
  }) async {
    final id = transfer['id']?.toString();
    if (id == null || id.isEmpty) {
      _showMessage('This transfer has no API identifier.');
      return;
    }

    final approve = status == 'APPROVED';
    final confirmReceipt = status == 'CONFIRMED';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          confirmReceipt
              ? 'Confirm transfer receipt?'
              : approve
              ? 'Approve transfer?'
              : 'Reject transfer?',
        ),
        content: Text(
          confirmReceipt
              ? 'Confirm that this transfer has been received at the destination prison.'
              : approve
              ? 'Approve this inmate transfer request?'
              : 'Reject this inmate transfer request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              confirmReceipt
                  ? 'Confirm receipt'
                  : approve
                  ? 'Approve'
                  : 'Reject',
            ),
          ),
        ],
      ),
    );

    if (accepted != true || !mounted) return;
    setState(() => _updatingIds.add(id));

    try {
      await _api.changeTransferStatus(id, status: status);

      if (!mounted) return;
      _showMessage(
        confirmReceipt
            ? 'Transfer receipt confirmed.'
            : approve
            ? 'Transfer approved.'
            : 'Transfer rejected.',
      );
      await _loadTransfers();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _updatingIds.remove(id));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _value(Map<String, dynamic> transfer, String key) {
    final value = transfer[key]?.toString().trim();
    return value == null || value.isEmpty ? 'Not provided' : value;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F3),
      appBar: AppBar(
        backgroundColor: deepGreen,
        foregroundColor: Colors.white,
        title: Text(
          widget.transferId != null
              ? 'Transfer Details'
              : widget.pendingOnly
              ? 'Transfer Requests'
              : 'Transfer History',
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadTransfers,
        child: _isLoading
            ? ListView(
                children: [
                  SizedBox(
                    height: 300,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              )
            : _error != null
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Center(
                    child: ElevatedButton(
                      onPressed: _loadTransfers,
                      child: const Text('Retry'),
                    ),
                  ),
                ],
              )
            : _transfers.isEmpty
            ? ListView(
                children: const [
                  SizedBox(
                    height: 300,
                    child: Center(child: Text('No transfer records found.')),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _transfers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final transfer = _transfers[index];
                  final id = transfer['id']?.toString() ?? '';
                  final status = _value(transfer, 'status').toUpperCase();
                  final isPending = status == 'PENDING';
                  final isApproved = status == 'APPROVED';
                  final isUpdating = _updatingIds.contains(id);

                  return Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.swap_horiz, color: deepGreen),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _value(transfer, 'inmateName'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(status),
                                backgroundColor: status == 'PENDING'
                                    ? Colors.orange.shade100
                                    : Colors.grey.shade200,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('From: ${_value(transfer, 'sourcePrisonName')}'),
                          Text(
                            'To: ${_value(transfer, 'destinationPrisonName')}',
                          ),
                          const SizedBox(height: 6),
                          Text('Reason: ${_value(transfer, 'reason')}'),
                          if (isPending || isApproved) ...[
                            const SizedBox(height: 12),
                            if (isUpdating)
                              const Center(child: CircularProgressIndicator())
                            else if (isApproved)
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () => _decideTransfer(
                                    transfer,
                                    status: 'CONFIRMED',
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: deepGreen,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.verified),
                                  label: const Text('Confirm Transfer Receipt'),
                                ),
                              )
                            else
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _decideTransfer(
                                        transfer,
                                        status: 'REJECTED',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: maroon,
                                      ),
                                      child: const Text('Reject'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _decideTransfer(
                                        transfer,
                                        status: 'APPROVED',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: deepGreen,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Approve'),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class CommissionerNotificationsScreen extends StatefulWidget {
  const CommissionerNotificationsScreen({super.key});

  @override
  State<CommissionerNotificationsScreen> createState() =>
      _CommissionerNotificationsScreenState();
}

class _CommissionerNotificationsScreenState
    extends State<CommissionerNotificationsScreen> {
  static const Color deepGreen = Color(0xFF344B3B);

  final CommissionerApiService _api = CommissionerApiService();
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final notifications = await _api.getNotifications();
      if (!mounted) return;
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _markRead(Map<String, dynamic> notification) async {
    final id = notification['id']?.toString();
    if (id == null || id.isEmpty) return;

    try {
      await _api.markNotificationRead(id);
      await _loadNotifications();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _markAllRead() async {
    try {
      await _api.markAllNotificationsRead();
      await _loadNotifications();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _openNotification(Map<String, dynamic> notification) async {
    final type = notification['type']?.toString().toUpperCase() ?? '';
    final relatedRecordId = notification['relatedRecordId']?.toString().trim();

    await _markRead(notification);
    if (!mounted) return;

    if (type.contains('TRANSFER')) {
      if (relatedRecordId == null || relatedRecordId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This transfer notification has no transfer ID.'),
          ),
        );
        return;
      }

      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              CommissionerTransfersScreen(transferId: relatedRecordId),
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(notification['title']?.toString() ?? 'Notification'),
        content: Text(notification['message']?.toString() ?? ''),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F3),
      appBar: AppBar(
        backgroundColor: deepGreen,
        foregroundColor: Colors.white,
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: _markAllRead,
            child: const Text(
              'Read all',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: _isLoading
            ? ListView(
                children: [
                  SizedBox(
                    height: 300,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              )
            : _error != null
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Center(
                    child: ElevatedButton(
                      onPressed: _loadNotifications,
                      child: const Text('Retry'),
                    ),
                  ),
                ],
              )
            : _notifications.isEmpty
            ? ListView(
                children: const [
                  SizedBox(
                    height: 300,
                    child: Center(child: Text('No notifications.')),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _notifications.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = _notifications[index];
                  final isRead = item['isRead'] == true;
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        isRead
                            ? Icons.notifications_none
                            : Icons.notifications_active_outlined,
                        color: deepGreen,
                      ),
                      title: Text(item['title']?.toString() ?? 'Notification'),
                      subtitle: Text(item['message']?.toString() ?? ''),
                      onTap: () => _openNotification(item),
                      trailing: isRead
                          ? null
                          : TextButton(
                              onPressed: () => _markRead(item),
                              child: const Text('Mark read'),
                            ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
