import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../database/database_helper.dart';
import '../models/airplane.dart';
import '../models/manufacturer.dart';
import '../theme/app_theme.dart';

class AirplaneFormScreen extends StatefulWidget {
  final Airplane? airplane;
  const AirplaneFormScreen({super.key, this.airplane});

  @override
  State<AirplaneFormScreen> createState() => _AirplaneFormScreenState();
}

class _AirplaneFormScreenState extends State<AirplaneFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _db = DatabaseHelper();

  late TextEditingController _modelCtrl;
  late TextEditingController _maxFuelCtrl;
  late TextEditingController _maxRangeCtrl;
  late TextEditingController _paxCtrl;

  List<Manufacturer> _manufacturers = [];
  int? _selectedManufacturerId;
  bool _saving = false;

  bool get _isEditing => widget.airplane != null;

  @override
  void initState() {
    super.initState();
    final a = widget.airplane;
    _modelCtrl = TextEditingController(text: a?.model ?? '');
    _maxFuelCtrl = TextEditingController(text: a != null ? a.maxFuel.toString() : '');
    _maxRangeCtrl = TextEditingController(text: a != null ? a.maxFlightRange.toString() : '');
    _paxCtrl = TextEditingController(text: a != null ? a.passengerCapacity.toString() : '');
    _selectedManufacturerId = a?.manufacturerId;
    _loadManufacturers();
  }

  Future<void> _loadManufacturers() async {
    final m = await _db.getAllManufacturers();
    setState(() => _manufacturers = m);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedManufacturerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Please select a manufacturer'),
        backgroundColor: AppTheme.danger, behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
      return;
    }

    setState(() => _saving = true);
    try {
      final maxFuel = double.parse(_maxFuelCtrl.text);
      final airplane = Airplane(
        id: widget.airplane?.id,
        model: _modelCtrl.text.trim(),
        passengerCapacity: int.parse(_paxCtrl.text),
        maxFuel: maxFuel,
        currentFuel: _isEditing ? widget.airplane!.currentFuel : maxFuel,
        maxFlightRange: double.parse(_maxRangeCtrl.text),
        totalKmFlown: widget.airplane?.totalKmFlown ?? 0,
        manufacturerId: _selectedManufacturerId!,
      );

      if (_isEditing) {
        await _db.updateAirplane(airplane);
      } else {
        await _db.insertAirplane(airplane);
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Помилка збереження: $e'),
          backgroundColor: AppTheme.danger, behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _modelCtrl.dispose();
    _maxFuelCtrl.dispose();
    _maxRangeCtrl.dispose();
    _paxCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Update Aircraft' : 'Register New Aircraft'),
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppTheme.sidebarGradient)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(
                      _isEditing ? 'Update Aircraft Configuration' : 'Register New Aircraft',
                      style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.textMain),
                    ),
                    const SizedBox(height: 8),
                    Text('Fill in the aircraft details below.',
                      style: GoogleFonts.inter(fontSize: 14, color: AppTheme.textMuted)),
                    const SizedBox(height: 24),

                    // Model
                    TextFormField(
                      controller: _modelCtrl,
                      decoration: const InputDecoration(labelText: 'Aircraft Model Designation', hintText: 'e.g. 737 MAX 8'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Model is required' : null,
                    ),
                    const SizedBox(height: 16),

                    // Max Fuel
                    TextFormField(
                      controller: _maxFuelCtrl,
                      decoration: const InputDecoration(labelText: 'Max Fuel Capacity (L)', hintText: 'e.g. 15000'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        final n = double.tryParse(v);
                        if (n == null || n < 1) return 'Must be ≥ 1';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Max Range
                    TextFormField(
                      controller: _maxRangeCtrl,
                      decoration: const InputDecoration(labelText: 'Max Flight Range (km)', hintText: 'e.g. 5000'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        final n = double.tryParse(v);
                        if (n == null || n < 1) return 'Must be ≥ 1';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Passenger Capacity
                    TextFormField(
                      controller: _paxCtrl,
                      decoration: const InputDecoration(labelText: 'Maximum Seating Capacity', hintText: 'e.g. 189'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        final n = int.tryParse(v);
                        if (n == null || n < 1) return 'Must be ≥ 1';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Manufacturer dropdown
                    DropdownButtonFormField<int>(
                      initialValue: _selectedManufacturerId,
                      decoration: const InputDecoration(labelText: 'Manufacturer Identification'),
                      items: _manufacturers.map((m) => DropdownMenuItem(
                        value: m.id,
                        child: Text('${m.name} (${m.country}) – ID: ${m.id}'),
                      )).toList(),
                      onChanged: (v) => setState(() => _selectedManufacturerId = v),
                      validator: (v) => v == null ? 'Select a manufacturer' : null,
                    ),
                    const SizedBox(height: 32),

                    // Action buttons
                    Row(children: [
                      Expanded(child: OutlinedButton(
                        onPressed: _saving ? null : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      )),
                      const SizedBox(width: 16),
                      Expanded(child: ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_isEditing ? 'Confirm Updates' : 'Save Aircraft'),
                      )),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
