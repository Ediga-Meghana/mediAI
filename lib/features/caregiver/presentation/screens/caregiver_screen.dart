import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../../../core/theme/colors.dart';
import '../../../medicine/presentation/providers/medicine_provider.dart';

class CaregiverScreen extends ConsumerStatefulWidget {
  const CaregiverScreen({super.key});

  @override
  ConsumerState<CaregiverScreen> createState() => _CaregiverScreenState();
}

class _CaregiverScreenState extends ConsumerState<CaregiverScreen> {
  bool _isLinked = false;
  bool _notifyOnMissed = true;
  String _inviteLink = '';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    final box = Hive.box('settings');
    setState(() {
      _isLinked = box.get('caregiver_linked', defaultValue: false);
      _notifyOnMissed = box.get('caregiver_notify_missed', defaultValue: true);
      _inviteLink = box.get('caregiver_invite_link', defaultValue: '');
    });
  }

  void _generateInvite() async {
    final link = 'https://mediai.app/join/caregiver?code=${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
    final box = Hive.box('settings');
    await box.put('caregiver_invite_link', link);
    setState(() {
      _inviteLink = link;
    });
  }

  void _toggleLink() async {
    final nextState = !_isLinked;
    final box = Hive.box('settings');
    await box.put('caregiver_linked', nextState);
    setState(() {
      _isLinked = nextState;
    });
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: _inviteLink));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Invitation link copied to clipboard!'),
        backgroundColor: AppColors.taken,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final remindersAsync = ref.watch(remindersListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caregiver Dashboard'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Caregiver Connection',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 6),
            const Text(
              'Link a family member or caregiver to help track your medicine schedule. Caregivers receive alerts when critical doses are missed.',
              style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.3),
            ),
            const SizedBox(height: 24),

            // Connection card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: _isLinked ? AppColors.taken.withOpacity(0.3) : AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (_isLinked ? AppColors.taken : Colors.grey).withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isLinked ? Icons.people_rounded : Icons.people_outline_rounded,
                        color: _isLinked ? AppColors.taken : Colors.grey,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isLinked ? 'Linked: Emily Cole (Daughter)' : 'No Caregiver Linked',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isLinked ? 'Active tracker • Syncing logs' : 'Share invite to link tracker',
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isLinked,
                      activeColor: AppColors.taken,
                      onChanged: (val) => _toggleLink(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Invite Section
            if (!_isLinked) ...[
              Text(
                'Invite a Caregiver',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (_inviteLink.isEmpty)
                ElevatedButton.icon(
                  onPressed: _generateInvite,
                  icon: const Icon(Icons.link_rounded),
                  label: const Text('Generate Invite Link'),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _inviteLink,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, color: AppColors.primary),
                        onPressed: _copyToClipboard,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
            ],

            // Notifications Alert Settings
            Text(
              'Alert Configurations',
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Notify Caregiver on Missed Doses', style: TextStyle(fontSize: 14)),
              subtitle: const Text('Triggers immediate email/push alerts upon missed schedule timeline counts', style: TextStyle(fontSize: 11)),
              value: _notifyOnMissed,
              activeColor: AppColors.primary,
              contentPadding: EdgeInsets.zero,
              onChanged: (val) async {
                final box = Hive.box('settings');
                await box.put('caregiver_notify_missed', val);
                setState(() {
                  _notifyOnMissed = val;
                });
              },
            ),
            const SizedBox(height: 24),

            // Logs Timeline Feed
            Text(
              'Caregiver Log Summary Feed',
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            remindersAsync.when(
              data: (reminders) {
                // Show historical reminders (taken, missed, skipped)
                final history = reminders.where((r) => r.status != 'pending').toList();
                history.sort((a, b) => b.scheduledTime.compareTo(a.scheduledTime));

                if (history.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    alignment: Alignment.center,
                    child: Text('No historical logs tracked yet.', style: TextStyle(color: Colors.grey[500])),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: history.length > 5 ? 5 : history.length,
                  itemBuilder: (context, index) {
                    final r = history[index];
                    Color statusColor = AppColors.taken;
                    if (r.status == 'missed') statusColor = AppColors.missed;
                    else if (r.status == 'skipped') statusColor = AppColors.skipped;

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.history_toggle_off_rounded, color: statusColor),
                      title: Text('${r.medicineName} logged as ${r.status.toUpperCase()}'),
                      subtitle: Text(
                        'Scheduled: ${r.scheduledTime.toIso8601String().substring(0, 16).replaceFirst('T', ' ')}'
                        '${r.reason != null ? " • Reason: ${r.reason}" : ""}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
