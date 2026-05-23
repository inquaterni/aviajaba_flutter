import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../database/database_helper.dart';
import '../models/airplane.dart';
import '../theme/app_theme.dart';
import 'airplane_form_screen.dart';

class AirplaneListScreen extends StatefulWidget {
  const AirplaneListScreen({super.key});

  @override
  State<AirplaneListScreen> createState() => _AirplaneListScreenState();
}

class _AirplaneListScreenState extends State<AirplaneListScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  List<Airplane> _airplanes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAirplanes();
  }

  Future<void> _loadAirplanes() async {
    setState(() => _loading = true);
    try {
      final airplanes = await _db.getAllAirplanes();
      setState(() { _airplanes = airplanes; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) _showError('Помилка завантаження: $e');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg), backgroundColor: AppTheme.danger,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg), backgroundColor: AppTheme.flight,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  Future<void> _deleteAirplane(Airplane a) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Confirm Removal'),
      content: Text('Remove ${a.model} from the operational fleet?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
          onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ));
    if (ok == true) {
      try { await _db.deleteAirplane(a.id!); _showSuccess('${a.model} removed.'); _loadAirplanes(); }
      catch (e) { _showError('Помилка видалення: $e'); }
    }
  }

  Future<void> _showFlyDialog(Airplane a) async {
    final c = TextEditingController();
    final km = await showDialog<double>(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(children: [
        Icon(Icons.flight_takeoff, color: AppTheme.flight), const SizedBox(width: 8),
        Text('Fly ${a.model}'),
      ]),
      content: TextField(controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(labelText: 'Distance (km)', hintText: 'e.g. 500', suffixText: 'km'), autofocus: true),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppTheme.flight),
          onPressed: () { final v = double.tryParse(c.text); if (v != null && v > 0) { Navigator.pop(ctx, v); } },
          child: const Text('Fly')),
      ],
    ));
    if (km != null) {
      try { await _db.flyAirplane(a.id!, km); _showSuccess('${a.model} flew ${km.toStringAsFixed(1)} km!'); _loadAirplanes(); }
      catch (e) { _showError(e is ArgumentError ? e.message.toString() : 'Помилка польоту: $e'); }
    }
  }

  Future<void> _showRefuelDialog(Airplane a) async {
    final c = TextEditingController();
    final remaining = a.maxFuel - a.currentFuel;

    if (remaining <= 0) {
      _showSuccess('${a.model} tank is already full!');
      return;
    }

    final result = await showDialog<_RefuelResult>(context: context, builder: (ctx) {
      String? errorText;
      return StatefulBuilder(builder: (ctx, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          Icon(Icons.local_gas_station, color: AppTheme.primary), const SizedBox(width: 8),
          Expanded(child: Text('Refuel ${a.model}')),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              Icon(Icons.info_outline, size: 18, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(
                'Remaining capacity: ${remaining.toStringAsFixed(1)} L',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primary),
              )),
            ]),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Fuel Volume',
              hintText: 'Max ${remaining.toStringAsFixed(1)}',
              suffixText: 'L',
              errorText: errorText,
            ),
            autofocus: true,
            onChanged: (val) {
              final v = double.tryParse(val);
              setDialogState(() {
                if (v != null && v > remaining) {
                  errorText = 'Exceeds capacity by ${(v - remaining).toStringAsFixed(1)} L';
                } else {
                  errorText = null;
                }
              });
            },
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          OutlinedButton.icon(
            icon: const Icon(Icons.ev_station, size: 18),
            label: const Text('Fill to Full'),
            style: OutlinedButton.styleFrom(foregroundColor: AppTheme.flight),
            onPressed: () => Navigator.pop(ctx, _RefuelResult.full()),
          ),
          ElevatedButton(
            onPressed: () {
              final v = double.tryParse(c.text);
              if (v == null || v <= 0) return;
              if (v > remaining) {
                setDialogState(() {
                  errorText = 'Exceeds capacity by ${(v - remaining).toStringAsFixed(1)} L';
                });
                return;
              }
              Navigator.pop(ctx, _RefuelResult.amount(v));
            },
            child: const Text('Refuel'),
          ),
        ],
      ));
    });

    if (result != null) {
      try {
        if (result.isFull) {
          await _db.refuelAirplaneToFull(a.id!);
          _showSuccess('${a.model} tank filled to full!');
        } else {
          await _db.refuelAirplane(a.id!, result.value!);
          _showSuccess('${a.model} refueled with ${result.value!.toStringAsFixed(1)} L!');
        }
        _loadAirplanes();
      } catch (e) {
        _showError(e is ArgumentError ? e.message.toString() : 'Помилка заправки: $e');
      }
    }
  }


  Future<void> _navigateToForm({Airplane? airplane}) async {
    final refresh = await Navigator.push<bool>(context,
      MaterialPageRoute(builder: (_) => AirplaneFormScreen(airplane: airplane)));
    if (refresh == true) { _loadAirplanes(); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildDrawer(),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(expandedHeight: 140, floating: false, pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text('Aircraft Fleet', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 20)),
              background: Container(decoration: const BoxDecoration(gradient: AppTheme.sidebarGradient)),
            ),
            actions: [
              Padding(padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(onPressed: () => _navigateToForm(),
                  icon: const Icon(Icons.add, size: 20), label: const Text('Register'),
                  style: FilledButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.2),
                    foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
            ],
          ),
        ],
        body: RefreshIndicator(onRefresh: _loadAirplanes, color: AppTheme.primary,
          child: _loading ? const Center(child: CircularProgressIndicator())
            : _airplanes.isEmpty ? _buildEmptyState() : _buildList()),
      ),
    );
  }

  Widget _buildDrawer() => Drawer(child: Column(children: [
    Container(width: double.infinity, padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
      decoration: const BoxDecoration(gradient: AppTheme.sidebarGradient),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('✈️ AviaJaba', style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 8),
        Text('Fleet Management System', style: GoogleFonts.inter(fontSize: 14, color: Colors.white70)),
      ])),
    ListTile(leading: const Icon(Icons.flight, color: AppTheme.primary),
      title: Text('Fleet Dashboard', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
      selected: true, selectedTileColor: AppTheme.primary.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onTap: () => Navigator.pop(context)),
  ]));

  Widget _buildEmptyState() => Center(child: Padding(padding: const EdgeInsets.all(48),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.airplanemode_inactive, size: 80, color: AppTheme.textMuted.withValues(alpha: 0.4)),
      const SizedBox(height: 24),
      Text('No aircraft registered yet', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textMain)),
      const SizedBox(height: 8),
      Text('Use the "Register" button above to add\nan airplane to the fleet.',
        textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 15, color: AppTheme.textMuted, height: 1.5)),
      const SizedBox(height: 32),
      ElevatedButton.icon(onPressed: () => _navigateToForm(), icon: const Icon(Icons.add), label: const Text('Register Aircraft')),
    ])));

  Widget _buildList() => ListView.builder(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
    itemCount: _airplanes.length,
    itemBuilder: (_, i) => _buildCard(_airplanes[i]));

  Widget _buildCard(Airplane a) {
    final fp = a.maxFuel > 0 ? (a.currentFuel / a.maxFuel).clamp(0.0, 1.0) : 0.0;
    final fc = fp > 0.5 ? AppTheme.flight : fp > 0.2 ? AppTheme.warning : AppTheme.danger;
    return Card(margin: const EdgeInsets.only(bottom: 12), child: Padding(padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: AppTheme.badgeBg, borderRadius: BorderRadius.circular(999)),
            child: Text('#${a.id}', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.badgeFg))),
          const SizedBox(width: 12),
          Expanded(child: Text(a.model, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textMain))),
          PopupMenuButton<String>(icon: const Icon(Icons.more_vert, color: AppTheme.textMuted),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (v) { if (v == 'edit') { _navigateToForm(airplane: a); } else if (v == 'delete') { _deleteAirplane(a); } },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18, color: AppTheme.warning), const SizedBox(width: 8), const Text('Edit')])),
              PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: AppTheme.danger), const SizedBox(width: 8), const Text('Delete')])),
            ]),
        ]),
        const SizedBox(height: 12),
        // Manufacturer
        if (a.manufacturerName != null)
          Row(children: [
            Icon(Icons.factory, size: 16, color: AppTheme.textMuted), const SizedBox(width: 6),
            Text('${a.manufacturerName} (${a.manufacturerCountry})',
              style: GoogleFonts.inter(fontSize: 13, color: AppTheme.textMuted, fontWeight: FontWeight.w500)),
          ]),
        const SizedBox(height: 12), const Divider(height: 1), const SizedBox(height: 12),
        // Stats
        Row(children: [
          _stat(Icons.airline_seat_recline_normal, 'Pax', a.passengerCapacity.toString()),
          _stat(Icons.route, 'Flown', '${a.totalKmFlown.toStringAsFixed(1)} km'),
          _stat(Icons.speed, 'Range', '${a.maxFlightRange.toStringAsFixed(0)} km'),
        ]),
        const SizedBox(height: 12),
        // Fuel gauge
        Row(children: [
          Icon(Icons.local_gas_station, size: 16, color: fc), const SizedBox(width: 8),
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: fp, backgroundColor: AppTheme.bgColor, color: fc, minHeight: 8))),
          const SizedBox(width: 8),
          Text('${a.currentFuel.toStringAsFixed(0)} / ${a.maxFuel.toStringAsFixed(0)}',
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textMuted)),
        ]),
        const SizedBox(height: 16),
        // Actions
        Row(children: [
          Expanded(child: FilledButton.icon(onPressed: () => _showFlyDialog(a),
            icon: const Icon(Icons.flight_takeoff, size: 18), label: const Text('Fly'),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.flight, padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
          const SizedBox(width: 10),
          Expanded(child: FilledButton.icon(onPressed: () => _showRefuelDialog(a),
            icon: const Icon(Icons.local_gas_station, size: 18), label: const Text('Refuel'),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primary, padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
        ]),
      ])));
  }

  Widget _stat(IconData icon, String label, String value) => Expanded(child: Row(children: [
    Icon(icon, size: 16, color: AppTheme.textMuted), const SizedBox(width: 4),
    Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textMuted, letterSpacing: 0.5)),
      Text(value, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textMain), overflow: TextOverflow.ellipsis),
    ])),
  ]));
}

/// Simple result type for the refuel dialog: either a specific amount or "fill to full".
class _RefuelResult {
  final bool isFull;
  final double? value;
  _RefuelResult.full() : isFull = true, value = null;
  _RefuelResult.amount(this.value) : isFull = false;
}
