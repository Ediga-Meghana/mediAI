import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:hive/hive.dart';
import '../../../../core/theme/colors.dart';
import '../providers/medicine_provider.dart';
import '../providers/adaptive_reminder_provider.dart';
import '../usecases/adaptive_reminder_service.dart';
import '../../../../onboarding/domain/entities/patient_profile.dart';
import '../../../reports/presentation/providers/adherence_provider.dart';
import '../../../reports/presentation/providers/tips_provider.dart';
import '../entities/medicine_reminder.dart';
import '../entities/medicine.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final medListAsync = ref.watch(medicinesListProvider);
    final remindersAsync = ref.watch(remindersListProvider);
    final stats = ref.watch(adherenceStatsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('MediAI Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.bolt_rounded, color: Colors.amber),
            tooltip: 'Seed Mock Misses (Test)',
            onPressed: () async {
              await ref.read(adaptiveReminderNotifierProvider.notifier).seedMockMissedDosesForTesting();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Seeded mock Friday misses! Reschedule suggestion calculated.'),
                    backgroundColor: Colors.amber,
                  ),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primary),
            tooltip: 'MediAI Chatbot',
            onPressed: () => context.push('/chat'),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add Medication',
            onPressed: () => context.push('/add-medicine'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              ref.read(authNotifierProvider.notifier).logout();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Refill Warnings Area
            medListAsync.when(
              data: (meds) {
                final lowStockMeds = meds.where((m) => m.stockCount <= m.refillThreshold).toList();
                if (lowStockMeds.isEmpty) return const SizedBox.shrink();
                
                return Column(
                  children: lowStockMeds.map((med) => _buildRefillBanner(med)).toList(),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            // 2. Headline Adherence Progress Card
            _buildAdherenceProgressCard(stats, theme),
            const SizedBox(height: 24),

            // Tips Carousel Nudge (Stage 6)
            _buildTipsCarousel(theme),
            const SizedBox(height: 24),

            // 3. Progressive Profile Completion Card Nudge (Stage 4)
            _buildProfileNudgeCard(theme),
            
            // 4. Adaptive Reminder AI Suggestions Area (Stage 5)
            _buildSuggestionsSection(theme),

            // 5. MMAS-8 Check-in Card Callout
            _buildMmas8CalloutCard(theme),
            const SizedBox(height: 24),

            // Portals & Services Quick Actions Grid (Stages 8, 9, 10)
            _buildPortalsGrid(theme),
            const SizedBox(height: 24),

            // 4. Dose Timeline Checklist
            Text(
              "Today's Schedule",
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 12),
            
            remindersAsync.when(
              data: (reminders) {
                // Filter reminders for today only
                final today = DateTime.now();
                final todayReminders = reminders.where((r) {
                  return r.scheduledTime.year == today.year &&
                      r.scheduledTime.month == today.month &&
                      r.scheduledTime.day == today.day;
                }).toList();

                // Sort chronologically
                todayReminders.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));

                if (todayReminders.isEmpty) {
                  return _buildEmptyTimelineCard(theme);
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: todayReminders.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final reminder = todayReminders[index];
                    return _buildTimelineReminderRow(reminder, theme);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error loading schedule: $err')),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildRefillBanner(Medicine med) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.missed.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.missed, width: 0.8),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.missed, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Refill Alert: ${med.name}',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.missed, fontSize: 13),
                ),
                Text(
                  'Only ${med.stockCount} pills remaining in stock (Limit: ${med.refillThreshold}).',
                  style: TextStyle(color: AppColors.missed.withOpacity(0.8), fontSize: 12),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              // Increase stock dialog
              _showRefillRefiller(med);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.missed,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(60, 32),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Refill', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _buildAdherenceProgressCard(AdherenceStats stats, ThemeData theme) {
    final pct = stats.adherencePercentage;
    Color statusColor = AppColors.missed;
    String feedback = "Needs attention";

    if (pct >= 85) {
      statusColor = AppColors.taken;
      feedback = "Excellent adherence!";
    } else if (pct >= 60) {
      statusColor = AppColors.pending;
      feedback = "Moderate adherence";
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circular Progress Indicator
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  value: pct / 100.0,
                  strokeWidth: 8,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              Text(
                '${pct.toStringAsFixed(0)}%',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Adherence Score',
                  style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  feedback,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Doses logged: ${stats.takenCount}/${stats.totalScheduled} total due.',
                  style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMmas8CalloutCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.secondary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.assignment_turned_in_rounded, color: AppColors.secondary, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Adherence Check-in',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Take our 2-week clinical adherence scale to log details for your doctor.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.secondary, size: 18),
              onPressed: () => context.push('/mmas8'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipsCarousel(ThemeData theme) {
    final tips = ref.watch(personalizedTipsProvider);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Personalized Health Guidelines',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            Icon(Icons.swipe_left_rounded, color: AppColors.primary.withOpacity(0.5), size: 16),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 125,
          child: PageView.builder(
            itemCount: tips.length,
            controller: PageController(viewportFraction: 0.95),
            itemBuilder: (context, index) {
              final tip = tips[index];
              IconData categoryIcon = Icons.lightbulb_outline_rounded;
              Color catColor = AppColors.primary;
              if (tip.category == 'Dietary') {
                categoryIcon = Icons.restaurant_rounded;
                catColor = AppColors.secondary;
              } else if (tip.category == 'Safety') {
                categoryIcon = Icons.gpp_maybe_rounded;
                catColor = AppColors.missed;
              }

              return Card(
                margin: const EdgeInsets.only(right: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: catColor.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(categoryIcon, color: catColor, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tip.title,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tip.description,
                              style: TextStyle(color: Colors.grey[700], fontSize: 11.5, height: 1.25),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProfileNudgeCard(ThemeData theme) {
    final box = Hive.box('patient_profile');
    final data = box.get('current_profile');
    if (data != null) {
      final profile = PatientProfile.fromJson(Map<String, dynamic>.from(data));
      if (profile.foodHabits != null) {
        return const SizedBox.shrink(); // Hide if already completed
      }
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.secondary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.secondary.withOpacity(0.2), width: 1.2),
      ),
      child: Row(
        children: [
          const Icon(Icons.stars_rounded, color: AppColors.secondary, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Unlock AI Safety Tips',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.secondary),
                ),
                const SizedBox(height: 2),
                Text(
                  'Add food habits and meal times to check medication interactions.',
                  style: TextStyle(color: Colors.grey[700], fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => context.push('/complete-profile'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(60, 36),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Setup', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionsSection(ThemeData theme) {
    final suggestionsAsync = ref.watch(adaptiveSuggestionsProvider);

    return suggestionsAsync.maybeWhen(
      data: (suggestions) {
        if (suggestions.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "AI Smart Reschedule Suggestions",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            ...suggestions.map((suggestion) {
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2), width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.lightbulb_rounded, color: Colors.orange, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Reschedule Alert: ${suggestion.medicineName}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${suggestion.explanation} Change reminder time to ${suggestion.suggestedTime}?',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey[800], height: 1.3),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            ref.read(adaptiveReminderNotifierProvider.notifier).dismissSuggestion(suggestion.id);
                          },
                          child: const Text('Dismiss', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            await ref.read(adaptiveReminderNotifierProvider.notifier).approveSuggestion(suggestion);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Reminder timing rescheduled successfully!'),
                                  backgroundColor: AppColors.taken,
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            minimumSize: const Size(60, 36),
                          ),
                          child: const Text('Approve', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  Widget _buildPortalsGrid(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Portals & Care Services',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildPortalActionCard(
                icon: Icons.people_rounded,
                label: 'Caregiver',
                color: AppColors.taken,
                onTap: () => context.push('/caregiver'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPortalActionCard(
                icon: Icons.medical_services_rounded,
                label: 'Physician',
                color: AppColors.primary,
                onTap: () => context.push('/doctor'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPortalActionCard(
                icon: Icons.document_scanner_rounded,
                label: 'PDF Reports',
                color: AppColors.secondary,
                onTap: () => context.push('/reports'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPortalActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyTimelineCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.healing_outlined, size: 50, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'No Doses Scheduled for Today',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 6),
              Text(
                'Add medications to start scheduling your daily reminder timeline.',
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineReminderRow(MedicineReminder reminder, ThemeData theme) {
    final status = reminder.status.toLowerCase();
    final timeStr = DateFormat('hh:mm a').format(reminder.scheduledTime);
    
    Color accentColor = AppColors.pending;
    IconData statusIcon = Icons.hourglass_empty_rounded;

    if (status == 'taken') {
      accentColor = AppColors.taken;
      statusIcon = Icons.check_circle_rounded;
    } else if (status == 'missed') {
      accentColor = AppColors.missed;
      statusIcon = Icons.cancel_rounded;
    } else if (status == 'skipped') {
      accentColor = AppColors.skipped;
      statusIcon = Icons.remove_circle_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withOpacity(0.2), width: 1.2),
      ),
      child: Row(
        children: [
          // Time Indicator Column
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                timeStr,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 2),
              Text(
                status.toUpperCase(),
                style: TextStyle(color: accentColor, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.8),
              ),
            ],
          ),
          const SizedBox(width: 20),
          
          // Medicine Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.medicineName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(
                  'Dose: 1 Unit', // Custom doses
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Interactive Controls
          if (status == 'pending') ...[
            IconButton(
              icon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.taken, size: 28),
              onPressed: () => _handleLogTaken(reminder),
            ),
            IconButton(
              icon: const Icon(Icons.block_rounded, color: AppColors.skipped, size: 24),
              onPressed: () => _showSkipReasonDialog(reminder),
            ),
          ] else if (status == 'missed' && reminder.reason == null) ...[
            // Prompt to add reason
            OutlinedButton(
              onPressed: () => _showMissedReasonDialog(reminder),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.missed,
                side: const BorderSide(color: AppColors.missed),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: const Size(60, 30),
              ),
              child: const Text('Add Reason', style: TextStyle(fontSize: 10)),
            ),
          ] else ...[
            Icon(statusIcon, color: accentColor, size: 26),
          ],
        ],
      ),
    );
  }

  // Camera photograph simulator or direct logger
  void _handleLogTaken(MedicineReminder reminder) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Log Medication Dose'),
          content: const Text(
            'Stage 3.5: You can opt to take a photograph of your medicine strip/bottle '
            'to verify the dose intake, or log it directly.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                context.pop();
                // Log directly without photo
                ref.read(medicineNotifierProvider.notifier).logReminderStatus(reminder, 'taken');
              },
              child: const Text('Log Directly'),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.camera_alt_rounded, size: 16),
              label: const Text('Photo Verify'),
              onPressed: () {
                context.pop();
                // Trigger simulated vision checks
                _runSimulatedPhotoVerification(reminder);
              },
            ),
          ],
        );
      },
    );
  }

  void _runSimulatedPhotoVerification(MedicineReminder reminder) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text('Gemini Vision verifying medication photo...')),
            ],
          ),
        );
      },
    );

    // Simulate verification delay
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) {
        context.pop(); // dismiss loading dialog
        ref.read(medicineNotifierProvider.notifier).logReminderStatus(reminder, 'taken');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dose verified with photo successfully!'),
            backgroundColor: AppColors.taken,
          ),
        );
      }
    });
  }

  void _showSkipReasonDialog(MedicineReminder reminder) {
    final reasons = ['Feeling better', 'Side effects', 'Forgot to take with meal', 'Sleeping', 'Other'];
    _showSelectionDialog(
      title: 'Reason for skipping',
      options: reasons,
      onSelect: (reason) {
        ref.read(medicineNotifierProvider.notifier).logReminderStatus(reminder, 'skipped', reason: reason);
      },
    );
  }

  void _showMissedReasonDialog(MedicineReminder reminder) {
    final reasons = ['Busy / Working', 'Traveling / Out of home', 'Forgot', 'Medication unavailable', 'Sleeping'];
    _showSelectionDialog(
      title: 'Reason for missing dose',
      options: reasons,
      onSelect: (reason) {
        ref.read(medicineNotifierProvider.notifier).logReminderStatus(reminder, 'missed', reason: reason);
      },
    );
  }

  void _showSelectionDialog({
    required String title,
    required List<String> options,
    required Function(String) onSelect,
  }) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: options.length,
              itemBuilder: (context, index) {
                final reason = options[index];
                return ListTile(
                  title: Text(reason, style: const TextStyle(fontSize: 14)),
                  onTap: () {
                    context.pop();
                    onSelect(reason);
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showRefillRefiller(Medicine med) {
    final controller = TextEditingController(text: '30');
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Refill ${med.name}'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Added tablet count'),
          ),
          actions: [
            TextButton(onPressed: () => context.pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                final added = int.tryParse(controller.text) ?? 0;
                if (added > 0) {
                  ref.read(medicineNotifierProvider.notifier).updateMedicineStock(med.id, med.stockCount + added);
                }
                context.pop();
              },
              child: const Text('Update Stock'),
            ),
          ],
        );
      },
    );
  }
}
