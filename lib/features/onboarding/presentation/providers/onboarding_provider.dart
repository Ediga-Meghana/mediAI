import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../domain/entities/patient_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/providers/language_provider.dart';
import '../../../../core/utils/time_parser.dart';

// Provides Profile Repository instance with safe Firebase/Firestore integration
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final box = Hive.box('patient_profile');
  FirebaseFirestore? firestore;
  String? uid;
  try {
    if (Firebase.apps.isNotEmpty) {
      firestore = FirebaseFirestore.instance;
      uid = ref.watch(currentUserProvider)?.uid;
    }
  } catch (_) {}
  return ProfileRepositoryImpl(profileBox: box, firestore: firestore, uid: uid);
});

// Chat message structure for conversational history
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  const ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

// Full State representation of the conversational onboarding flow
class OnboardingUiState {
  final List<ChatMessage> messages;
  final bool isTyping;
  final int step; // Rule-based step index (0-7). 8 means complete
  final String? error;
  final List<String> optionChips;
  final Map<String, dynamic> tempProfileData;
  final bool isSuccess;

  const OnboardingUiState({
    this.messages = const [],
    this.isTyping = false,
    this.step = 0,
    this.error,
    this.optionChips = const [],
    this.tempProfileData = const {},
    this.isSuccess = false,
  });

  OnboardingUiState copyWith({
    List<ChatMessage>? messages,
    bool? isTyping,
    int? step,
    String? error,
    List<String>? optionChips,
    Map<String, dynamic>? tempProfileData,
    bool? isSuccess,
  }) {
    return OnboardingUiState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
      step: step ?? this.step,
      error: error,
      optionChips: optionChips ?? this.optionChips,
      tempProfileData: tempProfileData ?? this.tempProfileData,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

class OnboardingNotifier extends StateNotifier<OnboardingUiState> {
  final ProfileRepository _profileRepository;
  final Ref _ref;
  GenerativeModel? _geminiModel;

  OnboardingNotifier(this._profileRepository, this._ref) : super(const OnboardingUiState()) {
    _initGemini();
    _startOnboarding();
  }

  void _initGemini() {
    // Read Gemini API Key from environment configurations
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    if (apiKey.isNotEmpty) {
      _geminiModel = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
        ),
      );
    }
  }

  void _startOnboarding() {
    // Initial welcome message from assistant
    const welcomeText = "Hi there! I'm your MediAI Assistant. 🌟 Let's build your profile together so I can personalize your medication reminders. First, what is your name?";
    state = OnboardingUiState(
      messages: [
        ChatMessage(text: welcomeText, isUser: false, timestamp: DateTime.now()),
      ],
      step: 0,
      optionChips: const [], // Names are typed
      tempProfileData: const {},
    );
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMessage = ChatMessage(text: text, isUser: true, timestamp: DateTime.now());
    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isTyping: true,
      error: null,
    );

    // If Gemini model is available, use it for processing
    if (_geminiModel != null) {
      await _processWithGemini(text);
    } else {
      // Otherwise, fall back to our rule-based state machine
      await _processWithStateMachine(text);
    }
  }

  // 1. RULE-BASED STATE MACHINE FALLBACK
  Future<void> _processWithStateMachine(String text) async {
    await Future.delayed(const Duration(milliseconds: 1000)); // Simulate thinking latency
    final currentStep = state.step;
    final currentData = Map<String, dynamic>.from(state.tempProfileData);
    
    String nextQuestion = "";
    List<String> nextChips = [];
    int nextStep = currentStep;
    String? validationError;

    switch (currentStep) {
      case 0: // Validate Name
        final name = text.trim();
        if (name.length < 2) {
          validationError = "Please enter a valid name (at least 2 letters).";
          nextQuestion = "Sorry, I didn't catch that. What is your name?";
        } else {
          currentData['name'] = name;
          nextStep = 1;
          nextQuestion = "Nice to meet you, $name! How old are you?";
          nextChips = ["18", "25", "35", "50", "65", "75"];
        }
        break;

      case 1: // Validate Age
        final ageVal = int.tryParse(text.replaceAll(RegExp(r'\D'), ''));
        if (ageVal == null || ageVal <= 0 || ageVal > 120) {
          validationError = "Please enter a valid age (1 to 120).";
          nextQuestion = "Could you tell me your age in numbers?";
          nextChips = ["18", "25", "35", "50", "65", "75"];
        } else {
          currentData['age'] = ageVal;
          nextStep = 2;
          nextQuestion = "Got it, $ageVal years old. What is your gender?";
          nextChips = ["Male", "Female", "Non-binary", "Prefer not to say"];
        }
        break;

      case 2: // Validate Gender
        final gender = text.trim();
        if (gender.isEmpty) {
          validationError = "Please select or type a gender.";
          nextQuestion = "What is your gender?";
          nextChips = ["Male", "Female", "Non-binary", "Prefer not to say"];
        } else {
          currentData['gender'] = gender;
          nextStep = 3;
          nextQuestion = "Which category best describes you? This helps me adapt my tone and settings.";
          nextChips = ["General Adult", "Elderly", "Pregnant", "Child"];
        }
        break;

      case 3: // Validate Category
        final category = text.trim().toLowerCase();
        final validCategories = ["general adult", "elderly", "pregnant", "child"];
        
        // Match approximate category matching
        String matchedCategory = "general adult";
        for (var c in validCategories) {
          if (category.contains(c) || c.contains(category)) {
            matchedCategory = c;
            break;
          }
        }

        currentData['patientCategory'] = matchedCategory;
        nextStep = 4;
        nextQuestion = "Are there any chronic conditions you manage? (e.g. Hypertension, Diabetes. Select multiple, or type 'None').";
        nextChips = ["None", "Hypertension", "Diabetes", "Asthma", "Heart Condition"];
        break;

      case 4: // Validate Conditions
        final input = text.trim().toLowerCase();
        List<String> conditionsList = [];
        if (input != "none" && input != "no" && input != "nothing") {
          // split by commas or words
          conditionsList = text.split(RegExp(r'[,;]')).map((c) => _capitalize(c.trim())).where((c) => c.isNotEmpty).toList();
        }
        currentData['conditions'] = conditionsList;
        nextStep = 5;
        nextQuestion = "What time do you usually wake up in the morning? (e.g., 07:00 AM or 08:30)";
        nextChips = ["06:00 AM", "07:00 AM", "08:00 AM", "09:00 AM"];
        break;

      case 5: // Validate Wake-up Time
        final parsedTime = TimeParser.parseTime(text);
        if (parsedTime == null) {
          validationError = "I couldn't parse that time. Please use a format like 07:00 AM or 08:30.";
          nextQuestion = "Could you tell me what time you wake up? (e.g., 7:00 AM)";
          nextChips = ["06:00 AM", "07:00 AM", "08:00 AM", "09:00 AM"];
        } else {
          currentData['wakeUpTime'] = parsedTime;
          nextStep = 6;
          nextQuestion = "And what time do you usually sleep at night? (e.g. 10:00 PM or 22:30)";
          nextChips = ["09:30 PM", "10:00 PM", "10:30 PM", "11:00 PM"];
        }
        break;

      case 6: // Validate Sleep Time
        final parsedTime = TimeParser.parseTime(text);
        if (parsedTime == null) {
          validationError = "I couldn't parse that time. Please use a format like 10:00 PM or 22:30.";
          nextQuestion = "What time do you go to sleep? (e.g., 10:00 PM)";
          nextChips = ["09:30 PM", "10:00 PM", "10:30 PM", "11:00 PM"];
        } else {
          currentData['sleepTime'] = parsedTime;
          nextStep = 7;
          nextQuestion = "Finally, what is your work shift type?";
          nextChips = ["Day Shift", "Night Shift", "Flexible"];
        }
        break;

      case 7: // Validate Work Shift
        final shiftInput = text.trim().toLowerCase();
        String matchedShift = "day";
        if (shiftInput.contains("night")) {
          matchedShift = "night";
        } else if (shiftInput.contains("flex")) {
          matchedShift = "flexible";
        }
        currentData['workShift'] = matchedShift;
        nextStep = 8;
        break;
    }

    if (validationError != null) {
      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(text: nextQuestion, isUser: false, timestamp: DateTime.now())
        ],
        error: validationError,
        isTyping: false,
      );
    } else if (nextStep == 8) {
      // Profile completes! Save profile
      final finalProfile = PatientProfile.fromJson(currentData);
      await _profileRepository.saveProfile(finalProfile);

      // Mark onboarding completed in settings Box
      final settingsBox = Hive.box('settings');
      await settingsBox.put('onboarding_completed', true);
      
      // Update local provider state
      _ref.read(onboardingCompletedProvider.notifier).state = true;

      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(
            text: "Fantastic, your profile is complete! 🎉 Let's redirect you to the dashboard.",
            isUser: false,
            timestamp: DateTime.now(),
          )
        ],
        tempProfileData: currentData,
        step: 8,
        isTyping: false,
        isSuccess: true,
      );
    } else {
      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(text: nextQuestion, isUser: false, timestamp: DateTime.now())
        ],
        tempProfileData: currentData,
        step: nextStep,
        optionChips: nextChips,
        isTyping: false,
      );
    }
  }

  // 2. GEMINI POWERED DIALOGUE PARSING
  Future<void> _processWithGemini(String text) async {
    // Generate prompt with full chat history
    final history = state.messages.map((m) {
      return m.isUser ? 'Patient: ${m.text}' : 'Assistant: ${m.text}';
    }).join('\n');

    final systemInstruction = """
You are MediAI's onboarding health assistant. Your goal is to guide the user in a friendly conversation to collect the following 8 fields:
1. Patient's name
2. Patient's age (must be an integer)
3. Patient's gender (Male/Female/Non-binary/Prefer not to say)
4. Patient's category (pregnant / child / elderly / general adult)
5. Current chronic conditions (e.g. Hypertension, Diabetes, Asthma, or None)
6. Wake-up time (HH:mm format)
7. Sleep time (HH:mm format)
8. Work shift style (day / night / flexible)

Ask only one question at a time. Keep your messages concise, empathetic, and friendly (especially for elderly users). Do not ask multiple questions in a single turn.

You must respond in JSON with two keys:
"message": The assistant's conversational response.
"profile": If all 8 fields are complete, return a full profile JSON object matching the format below. If not complete, return null.

Profile JSON structure:
{
  "name": "NAME",
  "age": AGE_INT,
  "gender": "GENDER",
  "patientCategory": "general adult | elderly | pregnant | child",
  "conditions": ["CONDITION_1", "CONDITION_2"],
  "wakeUpTime": "HH:MM",
  "sleepTime": "HH:MM",
  "workShift": "day | night | flexible"
}

Conversation so far:
$history
Assistant:
""";

    try {
      final response = await _geminiModel!.generateContent([Content.text(systemInstruction)]);
      final content = response.text;
      if (content == null) throw Exception("Empty response");

      final parsed = jsonDecode(content) as Map<String, dynamic>;
      final aiMessage = parsed['message'] as String? ?? "Sorry, could you repeat that?";
      final profileJson = parsed['profile'] as Map<String, dynamic>?;

      if (profileJson != null) {
        final profile = PatientProfile.fromJson(profileJson);
        await _profileRepository.saveProfile(profile);

        // Mark onboarding completed in settings Box
        final settingsBox = Hive.box('settings');
        await settingsBox.put('onboarding_completed', true);
        _ref.read(onboardingCompletedProvider.notifier).state = true;

        state = state.copyWith(
          messages: [
            ...state.messages,
            ChatMessage(text: aiMessage, isUser: false, timestamp: DateTime.now())
          ],
          isTyping: false,
          isSuccess: true,
        );
      } else {
        state = state.copyWith(
          messages: [
            ...state.messages,
            ChatMessage(text: aiMessage, isUser: false, timestamp: DateTime.now())
          ],
          isTyping: false,
        );
      }
    } catch (_) {
      // In case of any Gemini network errors, seamlessly delegate to state machine
      await _processWithStateMachine(text);
    }
  }

  // CAPITALIZE STRING
  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }


}

// Global provider for onboarding flow notifier
final onboardingNotifierProvider = StateNotifierProvider<OnboardingNotifier, OnboardingUiState>((ref) {
  final repo = ref.watch(profileRepositoryProvider);
  return OnboardingNotifier(repo, ref);
});
