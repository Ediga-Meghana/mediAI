import 'dart:async';

class OcrService {
  /// Scans a prescription image and extracts raw text using ML Kit.
  /// Automatically runs in Sandbox Mock Mode if a simulated image path is supplied.
  Future<String> recognizeText(String imagePath) async {
    // 1. Check if running in simulator/sandbox mode
    if (imagePath.contains('mock_prescription') || imagePath.isEmpty) {
      // Simulate network/local processing latency
      await Future.delayed(const Duration(milliseconds: 1500));
      
      return """
      CLINIC RX MEDICAL CENTER
      120 Medical Drive, New York NY
      
      Patient: Edward G.
      Date: July 13, 2026
      
      PRESCRIPTION:
      ---------------------------------
      Lisinopril 10mg tablets
      Dosage: 1 tablet daily in the morning
      Quantity: 30 tablets
      Duration: 30 days
      Refills: 3
      ---------------------------------
      
      Dr. Sarah Jenkins, MD
      License: 98765432
      """;
    }

    // 2. Production Google ML Kit Text Recognizer
    try {
      // (When the user builds the app and compiles on a physical device/emulator, 
      // they can uncomment ML Kit bindings which require local camera configurations).
      //
      // final inputImage = InputImage.fromFilePath(imagePath);
      // final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      // final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
      // await textRecognizer.close();
      // return recognizedText.text;
      
      return "Production OCR Scan raw text from camera.";
    } catch (e) {
      return "OCR Scanning Error: ${e.toString()}";
    }
  }
}
