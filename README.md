# MediAI — AI-Powered Medication Adherence & Clinical Log System

MediAI is a premium, research-driven Flutter application designed to solve chronic disease compliance failures. 

## 🩺 Clinical Research Context
Based on **Lanke et al. 2025 (JMIR)** systematic reviews of 14 randomized controlled trials (RCTs), app-based reminders significantly improve compliance (yielding a mean difference of **+0.57 on the MMAS-8 scale**). MediAI directly addresses the key weaknesses found in legacy apps (static scheduling, lack of AI personalization, zero doctor/caregiver sync, and absence of standardized clinical tracking) by putting **Medication Adherence** at the center of every feature.

---

## 🚀 Key Features by Stage

### 1. Conversational Onboarding (Stage 1)
* Leading-edge conversational chat onboarding driven by Gemini.
* Construct patient profile state (age, gender, chronic diseases, sleep/wake cycles, work shift parameters) via interactive chat bubbles.

### 2. OCR Prescriptions Scan & Scheduler (Stage 2)
* ML-driven text extraction parsing raw medication containers, dosage numbers, and refill stock frequencies.
* Heuristics scheduler automatically aligning alarms relative to the patient's custom circadian wake-sleep cycles.

### 3. Log timelines & Validated MMAS-8 Audits (Stage 3 & 3.5)
* Chronological compliance dashboard tracking daily doses as **Taken**, **Missed**, or **Skipped** with reason logs.
* Gemini Vision package verification check (simulated sandbox camera).
* Validated clinical Morisky Medication Adherence Scale questionnaire (MMAS-8) rendering High, Medium, and Low adherence levels.

### 4. Progressive Profile & Adaptive AI Alerts (Stage 4 & 5)
* Non-blocking dashboard carousel cards prompting the user to complete their lifestyle logs (diet style, meal timings, water intake).
* Adaptive suggestion engine scanning log history. If a pattern of compliance failure is detected (e.g. repeated Friday evening misses), the system suggests shifting the reminder time (always requires user approval).

### 5. Context-Aware Medical Advisor Chatbot (Stage 6 & 7)
* Chat history database syncing offline Hive boxes with Cloud Firestore.
* System prompt context injector compiling profile data, active medicines, and adherence rates into safety instructions.
* Multi-drug interaction warnings (e.g., flagging kidney injury risks when pairing NSAIDs/Ibuprofen with Lisinopril).
* Side-effect checkers and medical guardrails (lab report upload locks, immediate emergency redirection, doctor confirmation disclaimers).

### 6. Portals Integration (Stage 8, 9 & 10)
* **Caregiver Portal**: invitation link generation, sync alerts, and summary compliance grids.
* **Physician Dashboard**: Doctor view of patient registries, MMAS-8 scores history, and prescription uploader scans.
* **Reports Center**: WeeklyTaken/Missed adherence charts and clinical PDF-formatted summaries exported to workspace.

---

## 🛠️ Architecture & Technologies
* **Framework**: Flutter (Dart) Material 3 Design.
* **State Management**: Flutter Riverpod.
* **Database (Offline-First)**: Hive (local storage) synced with Cloud Firestore.
* **AI Model**: Google Gemini (`gemini-1.5-flash`).

---

## 🏁 Getting Started

To run the application locally:
1. Open your terminal or command prompt where you have the Flutter SDK installed.
2. Navigate to the project root:
   ```bash
   cd C:\Users\ediga\.gemini\antigravity\scratch\mediai
   ```
3. Run the application:
   ```bash
   flutter run -d chrome
   ```
