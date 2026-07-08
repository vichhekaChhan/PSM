import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _plateCtrl = TextEditingController();
  final _slotCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String _vehicleType = 'CAR';
  bool _loading = false;
  CheckInResponse? _result;

  final List<Map<String, dynamic>> _vehicleTypes = [
    {'type': 'CAR', 'icon': Icons.directions_car_rounded, 'label': 'Car'},
    {'type': 'MOTORCYCLE', 'icon': Icons.two_wheeler_rounded, 'label': 'Moto'},
    {'type': 'TRUCK', 'icon': Icons.local_shipping_rounded, 'label': 'Truck'},
    {'type': 'EV', 'icon': Icons.electric_car_rounded, 'label': 'EV'},
  ];

  @override
  void dispose() {
    _plateCtrl.dispose();
    _slotCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() { _loading = true; _result = null; });
    try {
      final res = await ApiService().checkIn(
        licensePlate: _plateCtrl.text.trim().toUpperCase(),
        slotNumber: _slotCtrl.text.trim(),
        vehicleType: _vehicleType,
        ownerName: _nameCtrl.text.trim(),
        ownerPhone: _phoneCtrl.text.trim(),
      );
      setState(() { _result = res; _loading = false; });
      _plateCtrl.clear();
      _slotCtrl.clear();
      _nameCtrl.clear();
      _phoneCtrl.clear();
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppTheme.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle Check-In')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (_result != null) ...[
              _buildSuccessCard(),
              const SizedBox(height: 20),
            ],
            _buildForm(),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.success.withOpacity(0.15), AppTheme.success.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.success.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppTheme.success.withOpacity(0.15), shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 40),
          ),
          const SizedBox(height: 12),
          const Text('Check-In Successful!',
              style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          _TicketRow(label: 'Ticket Number', value: _result!.ticketNumber, highlight: true),
          const Divider(color: Colors.white12, height: 24),
          _TicketRow(label: 'Slot', value: _result!.slotNumber),
          const SizedBox(height: 8),
          _TicketRow(label: 'License Plate', value: _result!.licensePlate),
          const SizedBox(height: 8),
          _TicketRow(label: 'Entry Time', value: _formatTime(_result!.entryTime)),
          const SizedBox(height: 8),
          _TicketRow(label: 'Rate', value: '\$${_result!.hourlyRate?.toStringAsFixed(2) ?? "2.00"}/hr'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.info_outline_rounded, color: AppTheme.textSecondary, size: 16),
                const SizedBox(width: 8),
                Text('Save ticket number for check-out',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Vehicle Information',
                style: TextStyle(color: AppTheme.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),

            // Vehicle type selector
            const Text('Vehicle Type', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            const SizedBox(height: 10),
            Row(
              children: _vehicleTypes.map((t) {
                final selected = _vehicleType == t['type'];
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _vehicleType = t['type']),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: selected ? AppTheme.primary.withOpacity(0.15) : AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: selected ? AppTheme.primary : Colors.transparent),
                      ),
                      child: Column(
                        children: [
                          Icon(t['icon'] as IconData,
                              color: selected ? AppTheme.primary : AppTheme.textSecondary, size: 22),
                          const SizedBox(height: 4),
                          Text(t['label'] as String,
                              style: TextStyle(
                                  color: selected ? AppTheme.primary : AppTheme.textSecondary,
                                  fontSize: 11,
                                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400)),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _plateCtrl,
              style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, letterSpacing: 2),
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'License Plate *',
                hintText: 'e.g. ABC-1234',
                prefixIcon: Icon(Icons.credit_card_rounded, color: AppTheme.textSecondary),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'License plate is required' : null,
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _slotCtrl,
              style: const TextStyle(color: AppTheme.textPrimary),
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Slot Number (optional)',
                hintText: 'Leave empty for auto-assign',
                prefixIcon: Icon(Icons.grid_view_rounded, color: AppTheme.textSecondary),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _nameCtrl,
              style: const TextStyle(color: AppTheme.textPrimary),
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Owner Name (optional)',
                prefixIcon: Icon(Icons.person_rounded, color: AppTheme.textSecondary),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _phoneCtrl,
              style: const TextStyle(color: AppTheme.textPrimary),
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone Number (optional)',
                prefixIcon: Icon(Icons.phone_rounded, color: AppTheme.textSecondary),
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Icon(Icons.login_rounded),
                label: Text(_loading ? 'Processing...' : 'Check In Vehicle'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} '
          '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}

class _TicketRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _TicketRow({required this.label, required this.value, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        Text(value,
            style: TextStyle(
                color: highlight ? AppTheme.primary : AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: highlight ? 16 : 13,
                letterSpacing: highlight ? 1 : 0)),
      ],
    );
  }
}
