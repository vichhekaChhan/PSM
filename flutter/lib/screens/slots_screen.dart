import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';

class SlotsScreen extends StatefulWidget {
  const SlotsScreen({super.key});

  @override
  State<SlotsScreen> createState() => _SlotsScreenState();
}

class _SlotsScreenState extends State<SlotsScreen>
    with SingleTickerProviderStateMixin {
  List<ParkingSlot> _slots = [];
  bool _loading = true;
  String _filterStatus = 'ALL';
  String _filterZone = 'ALL';
  late TabController _tabController;

  final List<String> _zones = ['ALL', 'A', 'B', 'C', 'D'];
  final List<String> _statuses = [
    'ALL',
    'AVAILABLE',
    'OCCUPIED',
    'RESERVED',
    'MAINTENANCE'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _zones.length, vsync: this);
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
      final slots = await ApiService().getAllSlots();
      setState(() {
        _slots = slots;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  List<ParkingSlot> get _filtered {
    return _slots.where((s) {
      final statusMatch = _filterStatus == 'ALL' || s.status == _filterStatus;
      final zoneMatch = _filterZone == 'ALL' || s.zone == _filterZone;
      return statusMatch && zoneMatch;
    }).toList();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'AVAILABLE':
        return AppTheme.available;
      case 'OCCUPIED':
        return AppTheme.occupied;
      case 'RESERVED':
        return AppTheme.reserved;
      case 'MAINTENANCE':
        return AppTheme.maintenance;
      default:
        return AppTheme.textSecondary;
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'HANDICAPPED':
        return Icons.accessible_rounded;
      case 'EV':
        return Icons.electric_car_rounded;
      case 'VIP':
        return Icons.star_rounded;
      default:
        return Icons.directions_car_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parking Slots'),
        actions: [
          IconButton(
              icon: const Icon(Icons.add_rounded),
              onPressed: _showAddSlotDialog),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.primary))
                : _buildGrid(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        children: [
          // Zone tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _zones
                  .map((z) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _FilterChip(
                          label: z == 'ALL' ? 'All Zones' : 'Zone $z',
                          selected: _filterZone == z,
                          onTap: () => setState(() => _filterZone = z),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          // Status filter
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _statuses
                  .map((s) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _FilterChip(
                          label: s == 'ALL' ? 'All Status' : _capitalize(s),
                          selected: _filterStatus == s,
                          onTap: () => setState(() => _filterStatus = s),
                          color: s == 'ALL' ? null : _statusColor(s),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('${_filtered.length} slots',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    final filtered = _filtered;
    if (filtered.isEmpty) {
      return const Center(
          child: Text('No slots found',
              style: TextStyle(color: AppTheme.textSecondary)));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.85,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, i) => _SlotCard(
          slot: filtered[i], statusColor: _statusColor, typeIcon: _typeIcon),
    );
  }

  String _capitalize(String s) => s[0] + s.substring(1).toLowerCase();

  void _showAddSlotDialog() {
    final numberCtrl = TextEditingController();
    final floorCtrl = TextEditingController(text: 'G');
    String zone = 'A';
    String type = 'REGULAR';
    double rate = 2.0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add Parking Slot',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: numberCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                      labelText: 'Slot Number (e.g. GA01)')),
              const SizedBox(height: 12),
              TextField(
                  controller: floorCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration:
                      const InputDecoration(labelText: 'Floor (G, 1, 2...)')),
              const SizedBox(height: 12),
              StatefulBuilder(
                  builder: (_, setS) => DropdownButtonFormField<String>(
                        value: zone,
                        dropdownColor: AppTheme.surfaceLight,
                        decoration: const InputDecoration(labelText: 'Zone'),
                        style: const TextStyle(color: AppTheme.textPrimary),
                        items: ['A', 'B', 'C', 'D']
                            .map((z) => DropdownMenuItem(
                                value: z, child: Text('Zone $z')))
                            .toList(),
                        onChanged: (v) => setS(() => zone = v ?? zone),
                      )),
              const SizedBox(height: 12),
              StatefulBuilder(
                  builder: (_, setS) => DropdownButtonFormField<String>(
                        value: type,
                        dropdownColor: AppTheme.surfaceLight,
                        decoration: const InputDecoration(labelText: 'Type'),
                        style: const TextStyle(color: AppTheme.textPrimary),
                        items: ['REGULAR', 'HANDICAPPED', 'EV', 'VIP']
                            .map((t) =>
                                DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) => setS(() => type = v ?? type),
                      )),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textSecondary))),
          ElevatedButton(
            onPressed: () async {
              try {
                await ApiService().createSlot(
                  slotNumber: numberCtrl.text.trim(),
                  slotType: type,
                  floor: floorCtrl.text.trim(),
                  zone: zone,
                  hourlyRate: rate,
                );
                Navigator.pop(ctx);
                _load();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(e.toString()),
                    backgroundColor: AppTheme.danger));
              }
            },
            child: const Text('Add Slot'),
          ),
        ],
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  final ParkingSlot slot;
  final Color Function(String) statusColor;
  final IconData Function(String) typeIcon;

  const _SlotCard(
      {required this.slot, required this.statusColor, required this.typeIcon});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(slot.status);
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: color.withOpacity(0.15), shape: BoxShape.circle),
            child: Icon(typeIcon(slot.slotType), color: color, size: 18),
          ),
          const SizedBox(height: 6),
          Text(slot.slotNumber,
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13)),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6)),
            child: Text(slot.status,
                style: TextStyle(
                    color: color, fontSize: 9, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 2),
          Text('\$${slot.hourlyRate}/hr',
              style:
                  const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  const _FilterChip(
      {required this.label,
      required this.selected,
      required this.onTap,
      this.color});

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? AppTheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color:
              selected ? activeColor.withOpacity(0.15) : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: selected ? activeColor : Colors.transparent),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? activeColor : AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400)),
      ),
    );
  }
}
