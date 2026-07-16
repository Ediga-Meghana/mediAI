import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../../medicine/presentation/providers/uuid_helper.dart';
import '../../../medicine/presentation/providers/medicine_provider.dart';
import '../../../reports/presentation/providers/adherence_provider.dart';
import '../../domain/entities/chat_message_record.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../data/repositories/chat_repository_impl.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/usecases/chat_context_compiler.dart';
import '../../../../onboarding/domain/entities/patient_profile.dart';

// Provides Chat Repository instance
final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final box = Hive.box('chat_history');
  FirebaseFirestore? firestore;
  String? uid;
  try {
    if (Firebase.apps.isNotEmpty) {
      firestore = FirebaseFirestore.instance;
      uid = ref.watch(currentUserProvider)?.uid;
    }
  } catch (_) {}
  return ChatRepositoryImpl(chatBox: box, firestore: firestore, uid: uid);
});

// Exposes current chat message records list
final chatHistoryProvider = FutureProvider<List<ChatMessageRecord>>((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  return repo.getMessages();
});

class ChatUiState {
  final List<ChatMessageRecord> messages;
  final bool isTyping;
  final String? error;

  const ChatUiState({
    this.messages = const [],
    this.isTyping = false,
    this.error,
  });

  ChatUiState copyWith({
    List<ChatMessageRecord>? messages,
    bool? isTyping,
    String? error,
  }) {
    return ChatUiState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
      error: error,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatUiState> {
  final ChatRepository _repository;
  final Ref _ref;
  GenerativeModel? _geminiModel;

  ChatNotifier(this._repository, this._ref) : super(const ChatUiState()) {
    _loadMessages();
    _initGemini();
  }

  void _initGemini() {
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    if (apiKey.isNotEmpty) {
      _geminiModel = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
      );
    }
  }

  Future<void> _loadMessages() async {
    final list = await _repository.getMessages();
    state = ChatUiState(messages: list);
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMsg = ChatMessageRecord(
      id: UuidHelper.generate(),
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    // Save and update state
    await _repository.saveMessage(userMsg);
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
    );

    // If Gemini model is active, trigger query
    if (_geminiModel != null) {
      await _queryGemini(text);
    } else {
      await _queryLocalMockBot(text);
    }
  }

  /// Triggers a simulated lab report upload and appends the restricted message notice
  Future<void> simulateLabReportUpload() async {
    state = state.copyWith(isTyping: true);
    await Future.delayed(const Duration(milliseconds: 1000));

    final systemMsg = ChatMessageRecord(
      id: UuidHelper.generate(),
      text: "I have received your lab report, but I cannot interpret it. It is saved in your records for your doctor to review.",
      isUser: false,
      timestamp: DateTime.now(),
      disclaimerAttached: false,
    );

    await _repository.saveMessage(systemMsg);
    state = state.copyWith(
      messages: [...state.messages, systemMsg],
      isTyping: false,
    );
  }

  Future<void> _queryGemini(String userQuery) async {
    try {
      // 1. Fetch current context parameters
      final profileBox = Hive.box('patient_profile');
      final profileData = profileBox.get('current_profile');
      if (profileData == null) throw Exception('Profile not setup');

      final profile = PatientProfile.fromJson(Map<String, dynamic>.from(profileData));
      final medicines = await _ref.read(medicineRepositoryProvider).getMedicines();
      final stats = _ref.read(adherenceStatsProvider);

      // 2. Compile system instruction context prompt
      final systemInstruction = ChatContextCompiler.compileSystemPrompt(
        profile: profile,
        medicines: medicines,
        stats: stats,
      );

      // 3. Setup Gemini content with conversational history
      final chatSession = _geminiModel!.startChat(
        systemInstruction: Content.system(systemInstruction),
      );

      final response = await chatSession.sendMessage(Content.text(userQuery));
      final replyText = response.text ?? "I didn't quite catch that.";

      final replyMsg = ChatMessageRecord(
        id: UuidHelper.generate(),
        text: replyText,
        isUser: false,
        timestamp: DateTime.now(),
        disclaimerAttached: replyText.contains('(Confirm with your doctor'),
      );

      await _repository.saveMessage(replyMsg);
      state = state.copyWith(
        messages: [...state.messages, replyMsg],
        isTyping: false,
      );
    } catch (_) {
      // Fallback if network or Gemini exceptions occur
      await _queryLocalMockBot(userQuery);
    }
  }

  Future<void> _queryLocalMockBot(String text) async {
    await Future.delayed(const Duration(milliseconds: 1200)); // Latency mock
    final textLower = text.toLowerCase();

    String replyText = "";
    bool disclaimer = true;

    // Fetch active meds to customize reply
    final medBox = Hive.box('medicines');
    final hasLisinopril = medBox.values.any((m) {
      final name = (m['name'] as String? ?? '').toLowerCase();
      return name.contains('lisinopril');
    });

    // 1. Symptom Explanation checks
    if (textLower.contains('dizzy') || textLower.contains('headache') || textLower.contains('side effect') || textLower.contains('symptom')) {
      if (hasLisinopril) {
        replyText = "Dizziness or feeling lightheaded is a common side effect of Lisinopril, which is a blood pressure medication. Ensure you rise slowly from sitting or lying positions. If it worsens, contact Dr. Sarah Jenkins. (Confirm with your doctor before making changes to your doses)";
      } else {
        replyText = "Symptoms and side effects can occur due to various reasons. Please seek professional clinical advice. (Confirm with your doctor before making changes to your doses)";
      }
    }
    // 2. Drug Interaction checks
    else if (textLower.contains('ibuprofen') || textLower.contains('advil') || textLower.contains('interaction') || textLower.contains('painkiller')) {
      if (hasLisinopril) {
        replyText = "Warning: Taking Ibuprofen (an NSAID painkiller) alongside Lisinopril can lead to potential drug-drug interactions. NSAIDs can decrease the effectiveness of Lisinopril in lowering blood pressure and increase the risk of serious kidney injury. (Confirm with your doctor before making changes to your doses)";
      } else {
        replyText = "Taking over-the-counter painkillers or vitamins with prescription medications can cause unforeseen interactions. (Confirm with your doctor before making changes to your doses)";
      }
    }
    // 3. Lab Report requests
    else if (textLower.contains('lab') || textLower.contains('report') || textLower.contains('pdf') || textLower.contains('blood report')) {
      replyText = "I have received your lab report, but I cannot interpret it. It is saved in your records for your doctor to review.";
      disclaimer = false;
    }
    // 4. Default Adherence reminders
    else {
      replyText = "I am here to help you stick to your medication schedule! Try logging your doses on time to maintain a high adherence rate. Let me know if you have side effect or drug-food interaction questions. (Confirm with your doctor before making changes to your doses)";
    }

    final replyMsg = ChatMessageRecord(
      id: UuidHelper.generate(),
      text: replyText,
      isUser: false,
      timestamp: DateTime.now(),
      disclaimerAttached: disclaimer,
    );

    await _repository.saveMessage(replyMsg);
    state = state.copyWith(
      messages: [...state.messages, replyMsg],
      isTyping: false,
    );
  }

  Future<void> clearLogs() async {
    await _repository.clearHistory();
    state = const ChatUiState();
  }
}

final chatNotifierProvider = StateNotifierProvider<ChatNotifier, ChatUiState>((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  return ChatNotifier(repo, ref);
});
