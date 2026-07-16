import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/colors.dart';
import '../providers/medicine_provider.dart';
import '../providers/ocr_parser_provider.dart';

class AddMedicineScreen extends ConsumerStatefulWidget {
  const AddMedicineScreen({super.key});

  @override
  ConsumerState<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends ConsumerState<AddMedicineScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _durationController = TextEditingController(text: '7');
  final _doctorController = TextEditingController();
  final _stockController = TextEditingController(text: '30');
  final _refillThresholdController = TextEditingController(text: '5');
  
  String _selectedFrequency = 'once daily';
  DateTime _startDate = DateTime.now();

  final List<String> _frequencies = [
    'once daily',
    'twice daily',
    'three times daily',
    'four times daily',
    'as needed'
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _durationController.dispose();
    _doctorController.dispose();
    _stockController.dispose();
    _refillThresholdController.dispose();
    super.dispose();
  }

  void _onSave() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final dosage = _dosageController.text.trim();
    final duration = int.parse(_durationController.text);
    final doctor = _doctorController.text.trim();
    final stock = int.parse(_stockController.text);
    final threshold = int.parse(_refillThresholdController.text);

    await ref.read(medicineNotifierProvider.notifier).addMedicine(
      name: name,
      dosage: dosage,
      frequency: _selectedFrequency,
      durationDays: duration,
      startDate: _startDate,
      doctorName: doctor.isEmpty ? null : doctor,
      stockCount: stock,
      refillThreshold: threshold,
    );

    final actionState = ref.read(medicineNotifierProvider);
    if (!actionState.hasError && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medication registered successfully! Reminders scheduled.'),
          backgroundColor: AppColors.taken,
        ),
      );
      context.pop();
    }
  }

  // Pre-fills form fields based on raw text scan results
  void _prefillFromOcr(Map<String, dynamic> data) {
    setState(() {
      _nameController.text = data['medicineName'] ?? '';
      _dosageController.text = data['dosage'] ?? '';
      _selectedFrequency = _frequencies.contains(data['frequency'])
          ? data['frequency']
          : 'once daily';
      _durationController.text = (data['durationDays'] ?? 10).toString();
      _doctorController.text = data['doctorName'] ?? '';
    });
  }

  // Displays the OCR prescription simulator modal
  void _showScanSimulator() {
    final textEditController = TextEditingController();
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Prescription Scanner Simulator',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              const Text(
                'Select a preconfigured sample prescription or paste prescription text directly to test the Gemini parsing.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 20),
              
              // Sample Lisinopril Option
              ListTile(
                leading: const Icon(Icons.description_outlined, color: AppColors.primary),
                title: const Text('Sample: Lisinopril 10mg Prescription'),
                subtitle: const Text('Once daily for 30 days by Dr. Sarah Jenkins'),
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: AppColors.border),
                  borderRadius: BorderRadius.circular(12),
                ),
                onTap: () {
                  context.pop();
                  ref.read(ocrParserProvider.notifier).scanAndParsePrescription('mock_prescription_lisinopril');
                },
              ),
              const SizedBox(height: 12),
              
              // Sample Amoxicillin Option
              ListTile(
                leading: const Icon(Icons.description_outlined, color: AppColors.secondary),
                title: const Text('Sample: Amoxicillin 500mg Prescription'),
                subtitle: const Text('Twice daily for 7 days by Dr. Albert Watson'),
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: AppColors.border),
                  borderRadius: BorderRadius.circular(12),
                ),
                onTap: () {
                  context.pop();
                  ref.read(ocrParserProvider.notifier).scanAndParsePrescription('mock_prescription_amoxicillin');
                },
              ),
              const SizedBox(height: 16),
              
              const Text('Or Paste Custom Raw Text:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextField(
                controller: textEditController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'e.g. Rx: Metformin 500mg, Take 1 tablet twice a day for 90 days. Dr. House',
                  hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                  fillColor: Colors.grey[50],
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              
              ElevatedButton(
                onPressed: () {
                  final text = textEditController.text.trim();
                  context.pop();
                  if (text.isNotEmpty) {
                    // Send pasted text as raw OCR text directly
                    ref.read(ocrParserProvider.notifier).scanAndParsePrescription('mock_pasted_text:$text');
                  }
                },
                child: const Text('Parse Custom Text'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ocrState = ref.watch(ocrParserProvider);
    final medSaveState = ref.watch(medicineNotifierProvider);
    final theme = Theme.of(context);

    // Listen to OCR changes to autofill form
    ref.listen<OcrState>(ocrParserProvider, (previous, next) {
      if (next.parsedData != null) {
        _prefillFromOcr(next.parsedData!);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Prescription parsed! Form populated.'),
            backgroundColor: AppColors.primary,
          ),
        );
        ref.read(ocrParserProvider.notifier).reset();
      }
      if (next.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Scanning failed: ${next.error}'),
            backgroundColor: AppColors.missed,
          ),
        );
        ref.read(ocrParserProvider.notifier).reset();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Medication'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
            label: const Text('Scan RX', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            onPressed: _showScanSimulator,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: medSaveState.isLoading || ocrState.isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text('Processing prescription details...', style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header tip
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: AppColors.primary),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'You can scan a prescription photograph to fill fields automatically using the "Scan RX" button.',
                                style: TextStyle(fontSize: 13, color: AppColors.primaryDark, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Medicine Name
                      Text('Medication Name', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Amoxicillin, Lisinopril',
                          prefixIcon: Icon(Icons.medication_liquid_rounded),
                        ),
                        validator: (value) => value == null || value.trim().isEmpty ? 'Please enter medicine name' : null,
                      ),
                      const SizedBox(height: 20),

                      // Dosage
                      Text('Dose / Strength', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _dosageController,
                        decoration: const InputDecoration(
                          hintText: 'e.g. 1 tablet, 500mg, 5ml',
                          prefixIcon: Icon(Icons.scale_outlined),
                        ),
                        validator: (value) => value == null || value.trim().isEmpty ? 'Please enter dose' : null,
                      ),
                      const SizedBox(height: 20),

                      // Frequency Dropdown
                      Text('Frequency', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _selectedFrequency,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.repeat_rounded),
                        ),
                        items: _frequencies.map((freq) {
                          return DropdownMenuItem(
                            value: freq,
                            child: Text(freq[0].toUpperCase() + freq.substring(1)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedFrequency = val;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 20),

                      // Duration & Start Date
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Duration (Days)', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _durationController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. 7, 30',
                                    prefixIcon: Icon(Icons.calendar_today_rounded),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) return 'Enter days';
                                    final val = int.tryParse(value);
                                    if (val == null || val <= 0) return 'Invalid days';
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Start Date', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _startDate,
                                      firstDate: DateTime.now().subtract(const Duration(days: 30)),
                                      lastDate: DateTime.now().add(const Duration(days: 365)),
                                    );
                                    if (picked != null) {
                                      setState(() {
                                        _startDate = picked;
                                      });
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.border),
                                      borderRadius: BorderRadius.circular(12),
                                      color: theme.inputDecorationTheme.fillColor,
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.event_note_rounded, color: Colors.grey, size: 20),
                                        const SizedBox(width: 10),
                                        Text(
                                          DateFormat('MMM dd, yyyy').format(_startDate),
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Prescribing Doctor (Optional)
                      Text('Doctor Name (Optional)', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _doctorController,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Dr. Watson',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Stock Management (Refill alerts)
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Pills Count (Stock)', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _stockController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. 30',
                                    prefixIcon: Icon(Icons.inventory_2_outlined),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) return 'Enter stock';
                                    final val = int.tryParse(value);
                                    if (val == null || val < 0) return 'Invalid stock';
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Low Stock Alert', style: theme.textTheme.titleLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _refillThresholdController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. 5',
                                    prefixIcon: Icon(Icons.notification_important_outlined),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) return 'Enter limit';
                                    final val = int.tryParse(value);
                                    if (val == null || val < 0) return 'Invalid limit';
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 36),

                      // Save Button
                      ElevatedButton(
                        onPressed: _onSave,
                        child: const Text('Save Medication'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
