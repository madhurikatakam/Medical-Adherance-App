import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrResult {
  String name;
  String dosage;
  String frequency;
  String rawText;

  OcrResult({
    this.name = '',
    this.dosage = '',
    this.frequency = 'Once',
    this.rawText = '',
  });
}

class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<OcrResult> processImage(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
    
    String rawText = recognizedText.text;
    
    return _parsePrescriptionText(rawText);
  }

  OcrResult _parsePrescriptionText(String text) {
    OcrResult result = OcrResult(rawText: text);
    
    List<String> lines = text.split('\n');
    RegExp dosageExp = RegExp(r'(\d+(?:\.\d+)?)\s*(mg|ml|mcg|g)', caseSensitive: false);
    RegExp freqTwice = RegExp(r'\b(twice|bd|bid|1-0-1)\b', caseSensitive: false);
    RegExp freqThrice = RegExp(r'\b(thrice|tds|tid|1-1-1)\b', caseSensitive: false);
    RegExp freqOnce = RegExp(r'\b(daily|od|1-0-0|0-1-0|0-0-1)\b', caseSensitive: false);
    RegExp nameExp = RegExp(r'\b(?:Tab|Cap|Syp|Inj|Injection)\.?\s+([A-Za-z0-9\-]+(?:\s+[A-Za-z0-9\-]+)?)\b', caseSensitive: false);

    for (String line in lines) {
      String trimmedLine = line.trim();
      String lowerLine = trimmedLine.toLowerCase();
      if (lowerLine.isEmpty) continue;
      
      // Dosage parsing
      if (result.dosage.isEmpty) {
        Match? match = dosageExp.firstMatch(lowerLine);
        if (match != null) {
          result.dosage = match.group(0) ?? '';
        }
      }

      // Frequency parsing
      if (freqThrice.hasMatch(lowerLine)) {
        result.frequency = 'Thrice';
      } else if (freqTwice.hasMatch(lowerLine)) {
        result.frequency = 'Twice';
      } else if (freqOnce.hasMatch(lowerLine)) {
        result.frequency = 'Once';
      }

      // Name parsing
      if (result.name.isEmpty) {
        Match? nameMatch = nameExp.firstMatch(trimmedLine);
        if (nameMatch != null) {
          result.name = nameMatch.group(1) ?? '';
        } else if (trimmedLine.length > 3 && !trimmedLine.contains(RegExp(r'\d'))) {
          result.name = trimmedLine;
        }
      }
    }

    return result;
  }

  void dispose() {
    _textRecognizer.close();
  }
}
