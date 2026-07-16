import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/colors.dart';
import '../../../medicine/domain/entities/medicine.dart';
import '../../../medicine/presentation/providers/medicine_provider.dart';
import '../../../medicine/presentation/providers/uuid_helper.dart';
import '../../../reports/presentation/providers/adherence_provider.dart';
import '../../../reports/domain/entities/mmas8_record.dart';
import '../../../../onboarding/domain/entities/patient_profile.dart';

class DoctorScreen extends ConsumerStatefulWidget {
  const DoctorScreen({super.key});

  @override
  ConsumerState<DoctorScreen> createState() => _DoctorScreenState();
}

class _DoctorScreenState extends ConsumerState<DoctorScreen> {
  PatientProfile? _activePatientProfile;
  List<Mmas8Record> _activePatientMmasList = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadActivePatientData();
  }

  void _loadActivePatientData() async {
    final profileBox = Hive.box('patient_profile');
    final profileData = profileBox.get('current_profile');
    if (profileData != null) {
      _activePatientProfile = PatientProfile.fromJson(Map<String, dynamic>.from(profileData));
    }

    final mmasBox = Hive.box('mmas8_records');
    final List<Mmas8Record> mmasList = [];
    for (final key in mmasBox.keys) {
      final data = mmasBox.get(key);
      if (data != null) {
        mmasList.add(Mmas8Record.fromJson(Map<String, dynamic>.from(data)));
      }
    }
    mmasList.sort((a, b) => b.date.compareTo(a.date));
    setState(() {
      _activePatientMmasList = mmasList;
    });
  }

  void _simulatePrescriptionUpload() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.receipt_long_rounded, color: AppColors.primary),
              SizedBox(width: 10),
              Text('Doctor Rx Uploader'),
            ],
          ),
          content: const Text(
            'Simulate uploading a paper prescription. MediAI will use OCR parsing to register '
            'the medication name, dosage frequency, refill stocks, and generate the timing schedule.',
          ),
          actions: [
            TextButton(onPressed: () => context.pop(), child: const Text('Cancel')),
            ElevatedButton.icon(
              icon: const Icon(Icons.document_scanner_rounded),
              label: const Text('Scan & Parse Rx'),
              onPressed: () {
                context.pop();
                _runMockRxParsing();
              },
            ),
          ],
        );
      },
    );
  }

  void _runMockRxParsing() async {
    setState(() {
      _isLoading = true;
    });

    // Mock parsing latency
    await Future.delayed(const Duration(milliseconds: 2000));

    // Simulated parsed medicine
    final parsedMed = Medicine(
      id: UuidHelper.generate(),
      name: 'Amlodipine 5mg',
      dosage: '1 tablet',
      frequency: 'once daily (morning)',
      durationDays: 60,
      startDate: DateTime.now(),
      doctorName: 'Dr. Sarah Jenkins',
      stockCount: 60,
      refillThreshold: 7,
      createdDate: DateTime.now(),
    );

    // Save medication using medicine provider notifier
    await ref.read(medicineNotifierProvider.notifier).addNewMedicine(parsedMed);

    setState(() {
      _isLoading = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prescription scanned successfully! Amlodipine 5mg added to schedules.'),
          backgroundColor: AppColors.taken,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final medListAsync = ref.watch(medicinesListProvider);
    final stats = ref.watch(adherenceStatsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Physician Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file_rounded),
            tooltip: 'Upload Rx Prescription',
            onPressed: _simulatePrescriptionUpload,
          ),
        ],
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Text(
                    'Physician Patient Tracker',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Review registered patient adherence levels, chronic conditions, and upload new prescriptions directly.',
                    style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.3),
                  ),
                  const SizedBox(height: 24),

                  // Patient lists title
                  Text(
                    'Patient Registry List (Active)',
                    style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  // User's own patient card
                  if (_activePatientProfile != null) 
                    _buildPatientReviewCard(
                      name: _activePatientProfile!.name,
                      age: _activePatientProfile!.age,
                      gender: _activePatientProfile!.gender,
                      conditions: _activePatientProfile!.conditions,
                      adherencePct: stats.adherencePercentage,
                      medsList: medListAsync.maybeWhen(data: (list) => list, orElse: () => []),
                      mmasRecords: _activePatientMmasList,
                      theme: theme,
                    ),

                  const SizedBox(height: 12),

                  // Mock Patient 2
                  _buildPatientReviewCard(
                    name: 'James Miller',
                    age: 64,
                    gender: 'Male',
                    conditions: const ['Hypertension', 'High Cholesterol'],
                    adherencePct: 94.2,
                    medsList: [
                      Medicine(
                        id: 'mock_1',
                        name: 'Atorvastatin 20mg',
                        dosage: '1 pill',
                        frequency: 'once daily (night)',
                        durationDays: 90,
                        startDate: DateTime.now(),
                        doctorName: 'Dr. Sarah Jenkins',
                        stockCount: 80,
                        refillThreshold: 10,
                        createdDate: DateTime.now(),
                      )
                    ],
                    mmasRecords: [
                      Mmas8Record(
                        id: 'mock_mmas_1',
                        date: DateTime.now().subtract(const Duration(days: 7)),
                        answers: const {1: 1, 2: 1, 3: 1, 4: 1, 5: 0, 6: 1, 7: 1, 8: 0},
                        score: 8.0,
                        adherenceLevel: 'High',
                      )
                    ],
                    theme: theme,
                  ),

                  const SizedBox(height: 12),

                  // Mock Patient 3
                  _buildPatientReviewCard(
                    name: 'Linda Davis',
                    age: 52,
                    gender: 'Female',
                    conditions: const ['Asthma', 'Chronic Gastritis'],
                    adherencePct: 58.5,
                    medsList: [
                      Medicine(
                        id: 'mock_2',
                        name: 'Albuterol Inhaler',
                        dosage: '2 puffs',
                        frequency: 'as needed',
                        durationDays: 30,
                        startDate: DateTime.now(),
                        doctorName: 'Dr. Albert Watson',
                        stockCount: 4,
                        refillThreshold: 5,
                        createdDate: DateTime.now(),
                      )
                    ],
                    mmasRecords: [
                      Mmas8Record(
                        id: 'mock_mmas_2',
                        date: DateTime.now().subtract(const Duration(days: 14)),
                        answers: const {1: 0, 2: 1, 3: 0, 4: 1, 5: 1, 6: 0, 7: 0, 8: 3},
                        score: 4.25,
                        adherenceLevel: 'Low',
                      )
                    ],
                    theme: theme,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildPatientReviewCard({
    required String name,
    required int age,
    required String gender,
    required List<String> conditions,
    required double adherencePct,
    required List<Medicine> medsList,
    required List<Mmas8Record> mmasRecords,
    required ThemeData theme,
  }) {
    Color pctColor = AppColors.taken;
    if (adherencePct < 60) pctColor = AppColors.missed;
    else if (adherencePct < 85) pctColor = AppColors.pending;

    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: pctColor.withOpacity(0.08),
          child: Text(
            '${adherencePct.toStringAsFixed(0)}%',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: pctColor),
          ),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$gender • Age $age • Conditions: ${conditions.join(', ')}'),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const SizedBox(height: 8),
                const Text('Active Medication Regimen:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                if (medsList.isEmpty)
                  const Text('No active medications logged.', style: TextStyle(color: Colors.grey, fontSize: 12))
                else
                  ...medsList.map((m) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('• ${m.name} (${m.dosage})', style: const TextStyle(fontSize: 12.5)),
                          Text('Refill Count: ${m.stockCount} left', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                        ],
                      ),
                    );
                  }),
                
                const SizedBox(height: 16),
                const Text('Morisky Scale Assessment History (MMAS-8):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                if (mmasRecords.isEmpty)
                  const Text('No clinical questionnaires completed yet.', style: TextStyle(color: Colors.grey, fontSize: 12))
                else
                  ...mmasRecords.map((r) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('• Survey Date: ${r.date.toIso8601String().substring(0, 10)}', style: const TextStyle(fontSize: 12.5)),
                          Text(
                            'Score: ${r.score.toStringAsFixed(1)}/8.0 (${r.adherenceLevel})',
                            style: TextStyle(
                              color: r.adherenceLevel == 'High' 
                                  ? AppColors.taken 
                                  : (r.adherenceLevel == 'Medium' ? AppColors.pending : AppColors.missed),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          )
        ],
      ),
    );
  }
}
