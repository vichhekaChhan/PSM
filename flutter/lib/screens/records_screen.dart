import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<ParkingRecord> _active = [];
  List<ParkingRecord> _all = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService().getActiveRecords(),
        ApiService().getAllRecords(),
      ]);
      setState(() {
        _active = results[0];
        _all = results[1];
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  List<ParkingRecord> _filtered(List<ParkingRecord> records) {
    if (_search.isEmpty) return records;
    final q = _search.toLowerCase();
    return records.where((r) =>
        r.licensePlate.toLowerCase().contains(q) ||
        r.slotNumber.toLowerCase().contains(q) ||
        r.ticketNumber.toLowerCase().contains(q) ||
        (r.ownerName?.toLowerCase().contains(q) ?? false)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parking Records'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primary,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: [
            Tab(text: 'Active (${_active.length})'),
            Tab(text: 'All (${_all.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildSearch(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildList(_filtered(_active), isActive: true),
                      _buildList(_filtered(_all)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        style: const TextStyle(color: AppTheme.textPrimary),
        decoration: InputDecoration(
          hintText: 'Search by plate, slot, ticket...',
          prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textSecondary),
          suffixIcon: _search.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, color: AppTheme.textSecondary),
                  onPressed: () => setState(() => _search = ''),
                )
              : null,
        ),
        onChanged: (v) => setState(() => _search = v),
      ),
    );
  }

  Widget _buildList(List<ParkingRecord> records, {bool isActive = false}) {
    if (records.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isActive ? Icons.car_rental_rounded : Icons.receipt_long_rounded,
                color: AppTheme.textSecondary, size: 48),
            const SizedBox(height: 12),
            Text(isActive ? 'No active vehicles' : 'No records found',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: records.length,
      itemBuilder: (context, i) => _RecordCard(record: records[i]),
    );
  }
}

class _RecordCard extends StatelessWidget {
  final ParkingRecord record;
  const _RecordCard({required this.record});

  Color get _statusColor {
    switch (record.paymentStatus) {
      case 'PAID': return AppTheme.success;
      case 'PENDING': return AppTheme.warning;
      default: return AppTheme.textSecondary;
    }
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} ${dt.day}/${dt.month}';
    } catch (_) {
      return iso;
    }
  }

  String _duration() {
    if (record.durationMinutes != null) {
      final h = record.durationMinutes! ~/ 60;
      final m = record.durationMinutes! % 60;
      return h > 0 ? '${h}h ${m}m' : '${m}m';
    }
    try {
      final entry = DateTime.parse(record.entryTime);
      final diff = DateTime.now().difference(entry);
      final h = diff.inHours;
      final m = diff.inMinutes % 60;
      return '${h}h ${m}m (ongoing)';
    } catch (_) {
      return '-';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = record.exitTime == null;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? AppTheme.warning.withOpacity(0.25) : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (isActive ? AppTheme.warning : AppTheme.textSecondary).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.directions_car_rounded,
                  color: isActive ? AppTheme.warning : AppTheme.textSecondary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.licensePlate,
                        style: const TextStyle(
                            color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 1)),
                    Text(record.ownerName ?? 'Unknown Owner',
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(record.paymentStatus,
                        style: TextStyle(color: _statusColor, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                  if (record.totalAmount != null) ...[
                    const SizedBox(height: 4),
                    Text('\$${record.totalAmount!.toStringAsFixed(2)}',
                        style: const TextStyle(color: AppTheme.success, fontWeight: FontWeight.w700, fontSize: 14)),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                _MetaItem(icon: Icons.grid_view_rounded, label: 'Slot', value: record.slotNumber),
                const _Divider(),
                _MetaItem(icon: Icons.login_rounded, label: 'Entry', value: _formatTime(record.entryTime)),
                if (record.exitTime != null) ...[
                  const _Divider(),
                  _MetaItem(icon: Icons.logout_rounded, label: 'Exit', value: _formatTime(record.exitTime!)),
                ],
                const _Divider(),
                _MetaItem(icon: Icons.timer_rounded, label: 'Duration', value: _duration()),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.confirmation_number_rounded, color: AppTheme.textSecondary, size: 14),
              const SizedBox(width: 6),
              Text(record.ticketNumber,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontFamily: 'monospace')),
              if (isActive) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('PARKED', style: TextStyle(color: AppTheme.warning, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _MetaItem({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 14),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: Colors.white12, margin: const EdgeInsets.symmetric(horizontal: 4));
  }
}
