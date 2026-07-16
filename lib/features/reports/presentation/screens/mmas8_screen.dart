import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/colors.dart';
import '../providers/adherence_provider.dart';

class Mmas8Screen extends ConsumerStatefulWidget {
  const Mmas8Screen({super.key});

  @override
  ConsumerState<Mmas8Screen> createState() => _Mmas8ScreenState();
}

class _Mmas8ScreenState extends ConsumerState<Mmas8Screen> {
  int _currentQuestionIndex = 0;
  final Map<int, int> _answers = {};

  final List<String> _questions = [
    "Do you sometimes forget to take your medicine?",
    "People sometimes miss their medicine for reasons other than forgetting. Over the past two weeks, were there any days when you did not take your medicine?",
    "Have you ever cut back or stopped taking your medicine without telling your doctor because you felt worse when you took it?",
    "When you travel or leave home, do you sometimes forget to bring along your medicine?",
    "Did you take all your medicine yesterday?", // Note: Reverse coded in clinical scoring
    "When you feel like your symptoms are under control, do you sometimes stop taking your medicine?",
    "Taking medicine every day is a real inconvenience for some people. Do you ever feel pressured about sticking to your treatment plan?",
    "How often do you have difficulty remembering to take all your medicine?", // Q8 Likert
  ];

  final List<String> _q8Options = [
    "Never / Rarely",
    "Once in a while",
    "Sometimes",
    "Usually",
    "All the time",
  ];

  void _onAnswerSelected(int val) {
    setState(() {
      _answers[_currentQuestionIndex + 1] = val;
    });

    if (_currentQuestionIndex < 7) {
      // Proceed to next question with a slight delay for visual feedback
      Future.delayed(const Duration(milliseconds: 250), () {
        if (mounted) {
          setState(() {
            _currentQuestionIndex++;
          });
        }
      });
    } else {
      // Submit questionnaire
      _submitSurvey();
    }
  }

  void _onBack() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _currentQuestionIndex--;
      });
    } else {
      context.pop();
    }
  }

  void _submitSurvey() async {
    await ref.read(mmas8NotifierProvider.notifier).submitMmas8(_answers);
    
    final state = ref.read(mmas8NotifierProvider);
    if (!state.hasError && mounted) {
      final results = Mmas8Scoring.calculate(_answers);
      final score = results['score'] as double;
      final level = results['level'] as String;

      _showResultsDialog(score, level);
    }
  }

  void _showResultsDialog(double score, String level) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        Color ratingColor = AppColors.missed;
        if (level == 'High') ratingColor = AppColors.taken;
        else if (level == 'Medium') ratingColor = AppColors.pending;

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Center(
            child: Text(
              'Assessment Complete',
              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.assignment_turned_in_rounded, size: 64, color: AppColors.primary),
              const SizedBox(height: 16),
              const Text(
                'Morisky Medication Adherence Score:',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                '${score.toStringAsFixed(2)} / 8.0',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: ratingColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$level Adherence',
                  style: TextStyle(color: ratingColor, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'This validated score is logged and will be shared in your doctor/caregiver reports.',
                style: TextStyle(color: Colors.grey, fontSize: 11),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () {
                  context.pop(); // dismiss dialog
                  context.pop(); // return to dashboard
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(140, 44),
                ),
                child: const Text('Back to Dashboard'),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final saveState = ref.watch(mmas8NotifierProvider);
    final theme = Theme.of(context);
    final progress = (_currentQuestionIndex + 1) / 8.0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _onBack,
        ),
        title: const Text('Adherence Assessment (MMAS-8)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: saveState.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Progress indicator
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'QUESTION ${_currentQuestionIndex + 1} OF 8',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Question box
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _questions[_currentQuestionIndex],
                            style: theme.textTheme.displayLarge?.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 48),

                          // Answers input
                          if (_currentQuestionIndex < 7) ...[
                            // Yes / No options for Q1-Q7
                            Row(
                              children: [
                                Expanded(
                                  child: _buildAnswerButton(
                                    label: 'YES',
                                    value: 0,
                                    isSelected: _answers[_currentQuestionIndex + 1] == 0,
                                    color: AppColors.missed,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildAnswerButton(
                                    label: 'NO',
                                    value: 1,
                                    isSelected: _answers[_currentQuestionIndex + 1] == 1,
                                    color: AppColors.taken,
                                  ),
                                ),
                              ],
                            ),
                          ] else ...[
                            // Likert options list for Q8
                            Expanded(
                              child: ListView.separated(
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _q8Options.length,
                                separatorBuilder: (context, index) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final optionText = _q8Options[index];
                                  final isSelected = _answers[8] == index;

                                  return InkWell(
                                    onTap: () => _onAnswerSelected(index),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                                      decoration: BoxDecoration(
                                        color: isSelected 
                                            ? AppColors.primary.withOpacity(0.06) 
                                            : theme.cardTheme.color,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: isSelected ? AppColors.primary : AppColors.border,
                                          width: isSelected ? 2 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isSelected 
                                                ? Icons.radio_button_checked_rounded 
                                                : Icons.radio_button_off_rounded,
                                            color: isSelected ? AppColors.primary : Colors.grey,
                                          ),
                                          const SizedBox(width: 16),
                                          Text(
                                            optionText,
                                            style: TextStyle(
                                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                              fontSize: 15,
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
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAnswerButton({
    required String label,
    required int value,
    required bool isSelected,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => _onAnswerSelected(value),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
            width: isSelected ? 2.0 : 1.0,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isSelected ? color : AppColors.onBackground,
            ),
          ),
        ),
      ),
    );
  }
}
