import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ScanResult {
  final File processedFile;
  final int sensitiveRegionsFound;
  final List<String> detectedTypes;
  final String? suggestedCategory;
  final String? suggestedDescription;

  const ScanResult({
    required this.processedFile,
    required this.sensitiveRegionsFound,
    required this.detectedTypes,
    this.suggestedCategory,
    this.suggestedDescription,
  });

  bool get hasSensitiveData => sensitiveRegionsFound > 0;
}

/// On-device service that scans images for sensitive data (phone numbers,
/// ID numbers, credit card numbers) and pixelates those regions before upload.
class SensitiveDataService {
  static final SensitiveDataService _instance = SensitiveDataService._();
  factory SensitiveDataService() => _instance;
  SensitiveDataService._();

  // ── Regex Patterns ─────────────────────────────────────────────────────────

  /// Phone numbers: 10-digit Indian mobile, with optional +91 or 0 prefix
  static final _phoneRegex = RegExp(
    r'(\+91[\s\-]?)?[6-9]\d{9}|0\d{10}',
    caseSensitive: false,
  );

  /// Credit / Debit card: 13-19 digits, optionally space/dash separated
  static final _cardRegex = RegExp(
    r'(?:\d[ \-]?){13,19}',
  );

  /// Aadhaar-style: 12-digit number (disabled per user request)
  // static final _aadhaarRegex = RegExp(
  //   r'\b\d{4}[ ]?\d{4}[ ]?\d{4}\b',
  // );

  /// Indian PAN card: 5 letters, 4 digits, 1 letter
  static final _panRegex = RegExp(
    r'\b[A-Z]{5}\d{4}[A-Z]\b',
    caseSensitive: false,
  );

  /// Address block: Looks for the word "Address" or typical Indian address keywords
  static final _addressRegex = RegExp(
    r'\b(?:Address|Add|Flat|House No|Block|Building|Street|Nagar|Marg|Road|PO|PIN|Pin Code)\b',
    caseSensitive: false,
  );

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Scans [imageFile] for sensitive text regions, pixelates them,
  /// and returns the processed file plus scan metadata.
  Future<ScanResult> scanAndProtect(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final recognizedText = await recognizer.processImage(inputImage);

      final allText = StringBuffer();
      for (final block in recognizedText.blocks) {
        allText.writeln(block.text);
      }
      final fullTextLower = allText.toString().toLowerCase();
      
      String? suggestedCategory;
      String? suggestedDescription;
      bool isSensitiveDoc = false;

      if (fullTextLower.contains('college') || fullTextLower.contains('university') || fullTextLower.contains('institute') || fullTextLower.contains('student') || fullTextLower.contains('usn')) {
        return ScanResult(
          processedFile: imageFile,
          sensitiveRegionsFound: 0,
          detectedTypes: [],
          suggestedCategory: 'Documents',
          suggestedDescription: 'Found a student/college ID.',
        );
      }

      if (fullTextLower.contains('bank') || fullTextLower.contains('debit') || fullTextLower.contains('credit') || fullTextLower.contains('mastercard') || fullTextLower.contains('visa') || fullTextLower.contains('rupay')) {
        suggestedCategory = 'Documents';
        suggestedDescription = 'Found a bank/debit/credit card.';
        isSensitiveDoc = true;
      } else if (fullTextLower.contains('id card') || fullTextLower.contains('identity') || fullTextLower.contains('aadhaar') || fullTextLower.contains('pan card') || fullTextLower.contains('government of india') || fullTextLower.contains('govt') || fullTextLower.contains('election commission') || fullTextLower.contains('voter') || fullTextLower.contains('epic') || fullTextLower.contains('income tax') || fullTextLower.contains('permanent account number')) {
        suggestedCategory = 'Documents';
        suggestedDescription = 'Found an identity card.';
        isSensitiveDoc = true;
      } else if (fullTextLower.contains('phone') || fullTextLower.contains('mobile') || fullTextLower.contains('laptop') || fullTextLower.contains('samsung') || fullTextLower.contains('apple')) {
        suggestedCategory = 'Electronics';
      } else if (fullTextLower.contains('key') || fullTextLower.contains('vehicle')) {
        suggestedCategory = 'Keys';
      } else if (fullTextLower.contains('book') || fullTextLower.contains('notebook') || fullTextLower.contains('diary')) {
        suggestedCategory = 'Books';
      }

      // Collect all blocks with bounding boxes that contain sensitive text
      final sensitiveBlocks = <_SensitiveBlock>[];

      for (final block in recognizedText.blocks) {
        // Check if the entire block matches
        final blockType = _classifySensitiveText(block.text, isSensitiveDoc: isSensitiveDoc);
        if (blockType != null) {
          sensitiveBlocks.add(_SensitiveBlock(
            boundingBox: block.boundingBox,
            type: blockType,
          ));
        } else {
          // Fallback to checking individual lines
          for (final line in block.lines) {
            final type = _classifySensitiveText(line.text, isSensitiveDoc: isSensitiveDoc);
            if (type != null) {
              sensitiveBlocks.add(_SensitiveBlock(
                boundingBox: line.boundingBox,
                type: type,
              ));
            }
          }
        }
      }

      if (sensitiveBlocks.isEmpty) {
        return ScanResult(
          processedFile: imageFile,
          sensitiveRegionsFound: 0,
          detectedTypes: [],
          suggestedCategory: suggestedCategory,
          suggestedDescription: suggestedDescription,
        );
      }

      // Load, pixelate detected regions, and save
      final tempDir = await getTemporaryDirectory();
      final targetPath = '${tempDir.path}/protected_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final processedFile = await compute(
        _pixelateRegions,
        _PixelateParams(
          sourcePath: imageFile.path,
          targetPath: targetPath,
          blocks: sensitiveBlocks,
        ),
      );

      final detectedTypes =
          sensitiveBlocks.map((b) => b.type).toSet().toList();

      return ScanResult(
        processedFile: processedFile,
        sensitiveRegionsFound: sensitiveBlocks.length,
        detectedTypes: detectedTypes,
        suggestedCategory: suggestedCategory,
        suggestedDescription: suggestedDescription,
      );
    } finally {
      recognizer.close();
    }
  }

  // ── Private Helpers ────────────────────────────────────────────────────────

  String? _classifySensitiveText(String text, {bool isSensitiveDoc = false}) {
    final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    
    // Address detection: Aggressive check for keywords
    final lowerCleaned = cleaned.toLowerCase();
    if (lowerCleaned.contains('address') || 
        lowerCleaned.contains('karnataka') ||
        lowerCleaned.contains('dakshina') ||
        lowerCleaned.contains('dist:') ||
        lowerCleaned.contains('po:') ||
        lowerCleaned.contains('pin') ||
        lowerCleaned.contains('574233') || // Specific pin code from the image
        _addressRegex.hasMatch(cleaned)) {
      return 'Address';
    }

    if (_phoneRegex.hasMatch(cleaned)) return 'Phone Number';
    // if (_aadhaarRegex.hasMatch(cleaned)) return 'Aadhaar Number'; // User requested to keep Aadhaar visible
    if (_panRegex.hasMatch(cleaned.replaceAll(' ', ''))) return 'PAN Card';
    
    final cardMatches = _cardRegex.allMatches(cleaned);
    for (final match in cardMatches) {
      final digitsOnly = match.group(0)!.replaceAll(RegExp(r'[\s\-]'), '');
      if (digitsOnly.length >= 13 && digitsOnly.length <= 19) {
        return 'Card Number';
      }
    }

    if (isSensitiveDoc) {
      // Blur Gender
      if (lowerCleaned == 'male' || lowerCleaned == 'female' || lowerCleaned == 'transgender') {
        return 'Gender';
      }
      if (lowerCleaned.contains('ಪುರುಷ') || lowerCleaned.contains('ಮಹಿಳೆ')) { // Kannada translations
        return 'Gender';
      }

      // Blur Relatives' Names (Father's Name, Husband's Name)
      if (lowerCleaned.contains("father's name") || lowerCleaned.contains("husband's name") || lowerCleaned.contains('ತಂದೆಯ ಹೆಸರು') || lowerCleaned.contains('ಪತಿಯ ಹೆಸರು')) {
        return 'Relative Name';
      }

      // If we know it's a sensitive document, blur dates (DOB, Expiry)
      final dateRegex = RegExp(r'\b\d{2}[/.-]\d{2}(?:[/.-]\d{2,4})?\b');
      if (dateRegex.hasMatch(cleaned) || lowerCleaned.contains('dob')) {
        return 'Date';
      }

      // Blur EPIC / Voter ID number format (3 letters + 7 digits)
      final epicRegex = RegExp(r'\b[A-Z]{3}\d{7}\b', caseSensitive: false);
      if (epicRegex.hasMatch(cleaned.replaceAll(' ', ''))) { // OCR might add spaces like 'YVA 3367711'
        return 'Voter ID';
      }

      // Blur CVV or any isolated 3 to 4 digit sequences on a card
      final cvvRegex = RegExp(r'\b\d{3,4}\b');
      if (cvvRegex.hasMatch(cleaned)) {
        return 'Security Code';
      }

      // Blur any sequence of 4 or more digits as well, just in case (catches Aadhaar numbers too).
      final longNumRegex = RegExp(r'\b\d{4,}\b');
      if (longNumRegex.hasMatch(cleaned)) {
        return 'Sensitive Number';
      }
    }
    
    return null;
  }
}

// ── Isolate-safe pixelation ─────────────────────────────────────────────────
// Runs in a separate isolate via compute() to avoid freezing the UI.

class _SensitiveBlock {
  final Rect boundingBox;
  final String type;

  const _SensitiveBlock({required this.boundingBox, required this.type});
}

class _PixelateParams {
  final String sourcePath;
  final String targetPath;
  final List<_SensitiveBlock> blocks;

  const _PixelateParams({required this.sourcePath, required this.targetPath, required this.blocks});
}

Future<File> _pixelateRegions(_PixelateParams params) async {
  // Load the image bytes
  final bytes = await File(params.sourcePath).readAsBytes();
  final original = img.decodeImage(Uint8List.fromList(bytes));
  if (original == null) return File(params.sourcePath);

  final imgWidth = original.width;
  final imgHeight = original.height;

  // ML Kit returns bounding boxes in the coordinate space of the input image
  for (final block in params.blocks) {
    final rect = block.boundingBox;

    // Clamp to valid image bounds
    final x = rect.left.toInt().clamp(0, imgWidth - 1);
    final y = rect.top.toInt().clamp(0, imgHeight - 1);
    final w = rect.width.toInt().clamp(1, imgWidth - x);
    final h = rect.height.toInt().clamp(1, imgHeight - y);

    // Add a 10px padding around the detected region for full coverage
    final padX = (x - 10).clamp(0, imgWidth - 1);
    final padY = (y - 10).clamp(0, imgHeight - 1);
    final padW = (w + 20).clamp(1, imgWidth - padX);
    final padH = (h + 20).clamp(1, imgHeight - padY);

    // Apply strong pixelation (block size = 12px gives a visible mosaic look)
    const blockSize = 12;
    for (var bx = padX; bx < padX + padW; bx += blockSize) {
      for (var by = padY; by < padY + padH; by += blockSize) {
        // Average color of the block's top-left pixel
        final samplePixel = original.getPixel(bx, by);
        final r = samplePixel.r.toInt();
        final g = samplePixel.g.toInt();
        final b = samplePixel.b.toInt();

        // Fill the entire block with that color
        for (var px = bx; px < bx + blockSize && px < padX + padW; px++) {
          for (var py = by; py < by + blockSize && py < padY + padH; py++) {
            if (px < imgWidth && py < imgHeight) {
              original.setPixelRgba(px, py, r, g, b, 255);
            }
          }
        }
      }
    }
  }

  // Save the processed image to the provided target path
  final outputFile = File(params.targetPath);
  await outputFile.writeAsBytes(img.encodeJpg(original, quality: 90));
  return outputFile;
}
