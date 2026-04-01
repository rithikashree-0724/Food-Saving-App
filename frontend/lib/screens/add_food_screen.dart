import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../blocs/food/food_bloc.dart';
import '../blocs/food/food_event.dart';
import '../blocs/food/food_state.dart';
import '../services/food_image_analysis_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/food_safety_engine.dart';
import '../utils/toast.dart';

class AddFoodScreen extends StatefulWidget {
  const AddFoodScreen({super.key});

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  final TextEditingController _eventNameController = TextEditingController();
  final TextEditingController _eventLocationController = TextEditingController();
  final TextEditingController _expectedAttendeesController = TextEditingController();
  final TextEditingController _preparedServingsController = TextEditingController();
  final TextEditingController _actualConsumptionController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _reheatedCountController = TextEditingController(text: '0');
  final ImagePicker _picker = ImagePicker();

  File? _selectedImage;
  DateTime _eventDate = DateTime.now();
  DateTime _cookedTime = DateTime.now().subtract(const Duration(hours: 1));
  DateTime _currentTime = DateTime.now();
  Timer? _clockTimer;

  String _selectedFoodType = 'Veg';
  String _selectedCategory = 'Rice';
  String _selectedStorage = 'Room Temp';
  String _selectedPackaging = 'Closed Container';
  String _selectedSmell = 'Normal';
  bool _reheated = false;
  bool _manualSurplusMarked = true;
  bool _analyzingImage = false;
  Map<String, dynamic> _imageAnalysis = const {
    'quality_score': 100,
    'flags': <String>[],
  };

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      setState(() => _currentTime = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _eventNameController.dispose();
    _eventLocationController.dispose();
    _expectedAttendeesController.dispose();
    _preparedServingsController.dispose();
    _actualConsumptionController.dispose();
    _nameController.dispose();
    _quantityController.dispose();
    _locationController.dispose();
    _reheatedCountController.dispose();
    super.dispose();
  }

  FoodSafetyResult get _liveResult => FoodSafetyEngine.evaluate(
        foodType: _selectedFoodType,
        category: _selectedCategory,
        cookedTime: _cookedTime,
        currentTime: _currentTime,
        storageType: _selectedStorage,
        packagingType: _selectedPackaging,
        reheated: _reheated,
        reheatedCount: int.tryParse(_reheatedCountController.text.trim()) ?? 0,
        smellCondition: _selectedSmell,
        flags: List<String>.from(_imageAnalysis['flags'] ?? const []),
        qualityScore: (_imageAnalysis['quality_score'] ?? 100) as int,
      );

  int get _predictedSurplus {
    final prepared = int.tryParse(_preparedServingsController.text.trim()) ?? 0;
    final consumed = int.tryParse(_actualConsumptionController.text.trim()) ?? 0;
    final expected = int.tryParse(_expectedAttendeesController.text.trim()) ?? 0;
    final expectedConsumption = consumed > 0 ? consumed : (expected * 0.85).round();
    return (prepared - expectedConsumption).clamp(0, prepared);
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 75);
    if (picked == null || !mounted) return;

    setState(() {
      _selectedImage = File(picked.path);
      _analyzingImage = true;
    });

    try {
      final analysis = await FoodImageAnalysisService.analyze(picked.path);
      if (!mounted) return;
      setState(() {
        _imageAnalysis = analysis;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _imageAnalysis = const {
          'quality_score': 55,
          'flags': <String>['contaminated'],
        };
      });
    } finally {
      if (mounted) setState(() => _analyzingImage = false);
    }
  }

  Future<void> _selectDateTime({
    required DateTime initialValue,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initialValue,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialValue),
    );
    if (time == null || !mounted) return;

    onSelected(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _submit() async {
    if (_eventNameController.text.trim().isEmpty ||
        _nameController.text.trim().isEmpty ||
        _quantityController.text.trim().isEmpty ||
        _locationController.text.trim().isEmpty) {
      showToast(context, AppCopy.text('required_details'), isError: true);
      return;
    }
    if (_selectedImage == null) {
      showToast(context, AppCopy.text('upload_photo_first'), isError: true);
      return;
    }

    final result = _liveResult;
    if (result.status == 'UNSAFE') {
      showToast(context, AppCopy.text('unsafe_warning'), isError: true);
      return;
    }

    final imageBase64 = base64Encode(await _selectedImage!.readAsBytes());
    if (!mounted) return;
    final mime = _selectedImage!.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';

    context.read<FoodBloc>().add(
          AddFoodDonation({
            'event_name': _eventNameController.text.trim(),
            'event_date': _eventDate.toIso8601String().split('T').first,
            'event_time': '${_eventDate.hour.toString().padLeft(2, '0')}:${_eventDate.minute.toString().padLeft(2, '0')}:00',
            'event_location': _eventLocationController.text.trim().isEmpty ? _locationController.text.trim() : _eventLocationController.text.trim(),
            'expected_attendees': int.tryParse(_expectedAttendeesController.text.trim()) ?? 0,
            'prepared_servings': int.tryParse(_preparedServingsController.text.trim()) ?? 0,
            'actual_consumption': int.tryParse(_actualConsumptionController.text.trim()) ?? 0,
            'predicted_surplus': _predictedSurplus,
            'manual_surplus_marked': _manualSurplusMarked,
            'item_name': _nameController.text.trim(),
            'category': _selectedCategory,
            'quantity': _quantityController.text.trim(),
            'remaining_quantity': _quantityController.text.trim(),
            'cooked_time': _cookedTime.toIso8601String(),
            'storage_type': _selectedStorage,
            'pickup_location': _locationController.text.trim(),
            'latitude': 12.9716,
            'longitude': 77.5946,
            'image_base64': 'data:$mime;base64,$imageBase64',
            'food_type': _selectedFoodType,
            'packaging_type': _selectedPackaging,
            'reheated': _reheated,
            'reheated_count': int.tryParse(_reheatedCountController.text) ?? 0,
            'smell_condition': _selectedSmell,
            'quality_score': result.qualityScore,
            'ai_flags': result.flags,
            'safety_status': result.status,
            'safety_score': result.score,
            'safety_reasons': result.reasons,
          }),
        );
  }

  @override
  Widget build(BuildContext context) {
    final result = _liveResult;
    final statusColor = result.status == 'SAFE'
        ? const Color(0xFF16A34A)
        : result.status == 'REVIEW'
            ? const Color(0xFFF59E0B)
            : const Color(0xFFDC2626);

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(AppCopy.text('add_food')),
        centerTitle: true,
      ),
      body: BlocListener<FoodBloc, FoodState>(
        listener: (context, state) {
          if (state is FoodActionSuccess) {
            showToast(context, state.message);
            Navigator.pop(context);
          } else if (state is FoodError) {
            showToast(context, state.message, isError: true);
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(AppCopy.text('event_details')),
              _buildField(
                label: AppCopy.text('event_name'),
                hint: AppCopy.textOr('Community Lunch', 'event_name'),
                controller: _eventNameController,
              ),
              const SizedBox(height: 16),
              _buildField(
                label: AppCopy.text('event_location'),
                hint: AppCopy.textOr('Hall / Venue', 'event_location'),
                controller: _eventLocationController,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ActionTile(
                      label: AppCopy.text('event_date_time'),
                      value: _formatDateTime(_eventDate),
                      onTap: () => _selectDateTime(
                        initialValue: _eventDate,
                        onSelected: (value) => setState(() => _eventDate = value),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildField(
                      label: AppCopy.text('expected_attendees'),
                      hint: '150',
                      controller: _expectedAttendeesController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildField(
                      label: AppCopy.text('prepared_servings'),
                      hint: '180',
                      controller: _preparedServingsController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildField(
                label: AppCopy.text('actual_consumption'),
                hint: '130',
                controller: _actualConsumptionController,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                value: _manualSurplusMarked,
                contentPadding: EdgeInsets.zero,
                title: Text(AppCopy.text('manual_surplus'), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${AppCopy.text('predicted_surplus')}: $_predictedSurplus ${AppCopy.textOr('servings', 'prepared_servings')}'),
                onChanged: (value) => setState(() => _manualSurplusMarked = value),
                activeThumbColor: AppTheme.primaryColor,
              ),
              const SizedBox(height: 24),
              _sectionTitle(AppCopy.text('food_inventory')),
              _buildField(
                label: AppCopy.text('food_item_name'),
                hint: AppCopy.textOr('Assorted Pastries', 'food_item_name'),
                controller: _nameController,
              ),
              const SizedBox(height: 16),
              _buildDropdown(
                label: AppCopy.text('food_type'),
                value: _selectedFoodType,
                items: const ['Veg', 'Non-Veg'],
                onChanged: (value) => setState(() => _selectedFoodType = value!),
              ),
              const SizedBox(height: 16),
              _buildDropdown(
                label: AppCopy.text('food_category'),
                value: _selectedCategory,
                items: const ['Rice', 'Curry', 'Bread', 'Snacks', 'Others'],
                onChanged: (value) => setState(() => _selectedCategory = value!),
              ),
              const SizedBox(height: 16),
              _buildField(
                label: AppCopy.text('quantity_label'),
                hint: AppCopy.textOr('10 kg', 'quantity_label'),
                controller: _quantityController,
              ),
              const SizedBox(height: 16),
              _buildImagePicker(),
              const SizedBox(height: 20),
              _buildTimeCard(),
              const SizedBox(height: 16),
              _buildStorageRow(),
              const SizedBox(height: 16),
              _buildDropdown(
                label: AppCopy.text('packaging_type'),
                value: _selectedPackaging,
                items: const ['Open', 'Closed Container', 'Sealed'],
                onChanged: (value) => setState(() => _selectedPackaging = value!),
              ),
              const SizedBox(height: 16),
              _buildDropdown(
                label: AppCopy.text('smell_condition'),
                value: _selectedSmell,
                items: const ['Normal', 'Slightly off', 'Bad'],
                onChanged: (value) => setState(() => _selectedSmell = value!),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                value: _reheated,
                contentPadding: EdgeInsets.zero,
                title: Text(AppCopy.text('reheated'), style: const TextStyle(fontWeight: FontWeight.bold)),
                onChanged: (value) => setState(() => _reheated = value),
                activeThumbColor: AppTheme.primaryColor,
              ),
              if (_reheated)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildField(
                    label: AppCopy.text('reheat_count'),
                    hint: AppCopy.textOr('Enter count', 'reheat_count'),
                    controller: _reheatedCountController,
                    keyboardType: TextInputType.number,
                  ),
                ),
              _buildField(
                label: AppCopy.text('pickup_location'),
                hint: AppCopy.textOr('123 Community Hub...', 'pickup_location'),
                icon: Icons.location_on_outlined,
                controller: _locationController,
              ),
              const SizedBox(height: 20),
              _buildLiveScoreCard(result, statusColor),
              const SizedBox(height: 12),
              _buildPredictionCard(),
              const SizedBox(height: 28),
              Text(
                AppCopy.text('donation_form_intro'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 20),
              BlocBuilder<FoodBloc, FoodState>(
                builder: (context, state) {
                  final loading = state is FoodLoading;
                  return ElevatedButton(
                    onPressed: loading ? null : _submit,
                    child: loading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(AppCopy.text('create_event_donation')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildPredictionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppCopy.text('predicted_surplus'), style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('$_predictedSurplus ${AppCopy.text('predicted_surplus_note')}'),
          const SizedBox(height: 6),
          Text(
            _manualSurplusMarked || _predictedSurplus > 0
                ? AppCopy.text('donation_triggered')
                : AppCopy.text('donation_trigger_tip'),
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppCopy.text('food_photo'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFD0D5DD)),
          ),
          child: Column(
            children: [
              if (_selectedImage != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(_selectedImage!, height: 180, width: double.infinity, fit: BoxFit.cover),
                )
              else
                Container(
                  height: 140,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(AppCopy.text('no_image_selected')),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _analyzingImage ? null : () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(AppCopy.text('capture')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _analyzingImage ? null : () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.upload_outlined),
                      label: Text(AppCopy.text('upload')),
                    ),
                  ),
                ],
              ),
              if (_analyzingImage) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
                const SizedBox(height: 8),
                Text(AppCopy.text('analyzing_image')),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD0D5DD)),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule_outlined),
            title: Text(AppCopy.text('cooked_time')),
            subtitle: Text(_formatDateTime(_cookedTime)),
            trailing: TextButton(
              onPressed: () => _selectDateTime(
                initialValue: _cookedTime,
                onSelected: (value) => setState(() => _cookedTime = value),
              ),
              child: Text(AppCopy.text('change')),
            ),
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.access_time_outlined),
            title: Text(AppCopy.text('current_time')),
            subtitle: Text(_formatDateTime(_currentTime)),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppCopy.text('storage_requirements'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(
          children: [
            _StorageOption(
              label: AppCopy.text('room_temp'),
              icon: Icons.thermostat,
              isSelected: _selectedStorage == 'Room Temp',
              onTap: () => setState(() => _selectedStorage = 'Room Temp'),
            ),
            const SizedBox(width: 8),
            _StorageOption(
              label: AppCopy.text('refrigerated'),
              icon: Icons.ac_unit,
              isSelected: _selectedStorage == 'Refrigerated',
              onTap: () => setState(() => _selectedStorage = 'Refrigerated'),
            ),
            const SizedBox(width: 8),
            _StorageOption(
              label: AppCopy.text('packed'),
              icon: Icons.inventory_2_outlined,
              isSelected: _selectedStorage == 'Packed',
              onTap: () => setState(() => _selectedStorage = 'Packed'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLiveScoreCard(FoodSafetyResult result, Color statusColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  result.status == 'SAFE'
                      ? AppCopy.text('safe_to_distribute')
                      : result.status == 'REVIEW'
                          ? AppCopy.text('needs_review')
                          : AppCopy.text('unsafe'),
                  style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              Text('${AppCopy.textOr('Score', 'quality_score')} ${result.score}', style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          Text('${AppCopy.text('quality_score')}: ${result.qualityScore}/100'),
          const SizedBox(height: 8),
          if (result.flags.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: result.flags.map((flag) => Chip(label: Text(flag.replaceAll('_', ' ')))).toList(),
            ),
          const SizedBox(height: 8),
          ...result.reasons.take(4).map((reason) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('- $reason'),
              )),
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required String hint,
    required TextEditingController controller,
    IconData? icon,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: icon != null ? Icon(icon, color: AppTheme.textSecondary) : null,
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: const InputDecoration(),
          items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}/'
        '${dateTime.month.toString().padLeft(2, '0')}/'
        '${dateTime.year} '
        '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

class _ActionTile extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _ActionTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD0D5DD)),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_outlined, color: AppTheme.primaryColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(value, style: const TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _StorageOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _StorageOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? AppTheme.primaryColor : const Color(0xFFD0D5DD)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isSelected ? Colors.white : AppTheme.primaryColor, size: 18),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
