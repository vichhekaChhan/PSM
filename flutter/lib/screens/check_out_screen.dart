import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';

class CheckOutScreen extends StatefulWidget {
  const CheckOutScreen({super.key});

  @override
  State<CheckOutScreen> createState() => _CheckOutScreenState();
}

class _CheckOutScreenState extends State<CheckOutScreen> {
  final _ticketCtrl = TextEditingController();
  String _paymentMethod = 'CASH';
  bool _loading = false;
  bool _looking = false;
  ParkingRecord? _preview;
  CheckOutResponse? _result;

  final List<Map<String, dynamic>> _paymentMethods = [
    {'method': 'CASH', 'icon': Icons.payments_rounded, 'label': 'Cash'},
    {'method': 'CARD', 'icon': Icons.credit_card_rounded, 'label': 'Card'},
    {
      'method': 'ONLINE',
      'icon': Icons.phone_android_rounded,
      'label': 'Online'
    },
  ];

  @override
  void dispose() {
    _ticketCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupTicket() async {
    final ticket = _ticketCtrl.text.trim();
    if (ticket.isEmpty) return;
    setState(() {
      _looking = true;
      _preview = null;
      _result = null;
    });
    try {
      final record = await ApiService().getRecordByTicket(ticket);
      setState(() {
        _preview = record;
        _looking = false;
      });
    } catch (e) {
      setState(() => _looking = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppTheme.danger,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  Future<void> _checkOut() async {
    setState(() {
      _loading = true;
      _result = null;
    });
    try {
      final res = await ApiService().checkOut(
        ticketNumber: _ticketCtrl.text.trim(),
        paymentMethod: _paymentMethod,
      );
      setState(() {
        _result = res;
        _loading = false;
        _preview = null;
      });
      _ticketCtrl.clear();
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppTheme.danger,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle Check-Out')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (_result != null) ...[
              _buildReceiptCard(),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _result = null),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('New Check-Out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primary,
                    side: const BorderSide(color: AppTheme.primary),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ] else ...[
              _buildTicketLookup(),
              if (_preview != null) ...[
                const SizedBox(height: 16),
                _buildPreviewCard(),
                const SizedBox(height: 16),
                _buildPaymentSection(),
                const SizedBox(height: 16),
                _buildCheckOutButton(),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTicketLookup() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Enter Ticket Number',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ticketCtrl,
                  style: const TextStyle(
                      color: AppTheme.textPrimary, fontWeight: FontWeight.w600),
                  decoration: const InputDecoration(
                    hintText: 'TKT-...',
                    prefixIcon: Icon(Icons.confirmation_number_rounded,
                        color: AppTheme.textSecondary),
                  ),
                  onSubmitted: (_) => _lookupTicket(),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 52,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
                ),
                child: IconButton(
                  onPressed: _looking ? null : _lookupTicket,
                  icon: _looking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppTheme.primary))
                      : const Icon(Icons.search_rounded,
                          color: AppTheme.primary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard() {
    final p = _preview;
    if (p == null) return const SizedBox.shrink();
    final duration = _calcDuration(p.entryTime);
    final estimated = _calcEstimated(p.entryTime);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.info.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: AppTheme.info.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.directions_car_rounded,
                    color: AppTheme.info, size: 22),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.licensePlate,
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1)),
                  Text(p.ownerName ?? 'Unknown Owner',
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13)),
                ],
              ),
            ],
          ),
          const Divider(color: Colors.white12, height: 24),
          _InfoRow(label: 'Ticket', value: p.ticketNumber),
          const SizedBox(height: 8),
          _InfoRow(label: 'Slot', value: p.slotNumber),
          const SizedBox(height: 8),
          _InfoRow(label: 'Entry Time', value: _formatTime(p.entryTime)),
          const SizedBox(height: 8),
          _InfoRow(label: 'Duration', value: duration),
          const Divider(color: Colors.white12, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Estimated Amount',
                  style:
                      TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
              Text(estimated,
                  style: const TextStyle(
                      color: AppTheme.warning,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Payment Method',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Row(
            children: _paymentMethods.map((m) {
              final selected = _paymentMethod == m['method'];
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _paymentMethod = m['method']),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.primary.withOpacity(0.15)
                          : AppTheme.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color:
                              selected ? AppTheme.primary : Colors.transparent),
                    ),
                    child: Column(
                      children: [
                        Icon(m['icon'] as IconData,
                            color: selected
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                            size: 24),
                        const SizedBox(height: 6),
                        Text(m['label'] as String,
                            style: TextStyle(
                                color: selected
                                    ? AppTheme.primary
                                    : AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w400)),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckOutButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _loading ? null : _checkOut,
        style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.warning, foregroundColor: Colors.black),
        icon: _loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.black))
            : const Icon(Icons.logout_rounded),
        label: Text(_loading ? 'Processing...' : 'Confirm Check-Out'),
      ),
    );
  }

  Widget _buildReceiptCard() {
    final r = _result;
    if (r == null) return const SizedBox.shrink();
    final hours = (r.durationMinutes / 60).ceil();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.warning.withOpacity(0.12),
            AppTheme.warning.withOpacity(0.04)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: AppTheme.warning.withOpacity(0.15),
                shape: BoxShape.circle),
            child: const Icon(Icons.receipt_long_rounded,
                color: AppTheme.warning, size: 40),
          ),
          const SizedBox(height: 12),
          const Text('Check-Out Complete',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          _InfoRow(label: 'License Plate', value: r.licensePlate),
          const SizedBox(height: 8),
          _InfoRow(label: 'Slot', value: r.slotNumber),
          const SizedBox(height: 8),
          _InfoRow(label: 'Entry', value: _formatTime(r.entryTime)),
          const SizedBox(height: 8),
          _InfoRow(label: 'Exit', value: _formatTime(r.exitTime)),
          const SizedBox(height: 8),
          _InfoRow(
              label: 'Duration',
              value: '${r.durationMinutes} min (~$hours hr)'),
          const Divider(color: Colors.white12, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Paid',
                  style:
                      TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
              Text('\$${r.totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                      color: AppTheme.warning,
                      fontSize: 28,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} ${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  String _calcDuration(String entryIso) {
    try {
      final entry = DateTime.parse(entryIso);
      final diff = DateTime.now().difference(entry);
      final h = diff.inHours;
      final m = diff.inMinutes % 60;
      return h > 0 ? '${h}h ${m}m' : '${m}m';
    } catch (_) {
      return '-';
    }
  }

  String _calcEstimated(String entryIso) {
    try {
      final entry = DateTime.parse(entryIso);
      final hours = DateTime.now().difference(entry).inMinutes / 60;
      final amount = (hours.ceil() * 2.0);
      return '\$${amount.toStringAsFixed(2)}';
    } catch (_) {
      return '-';
    }
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style:
                const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        Text(value,
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13)),
      ],
    );
  }
}
