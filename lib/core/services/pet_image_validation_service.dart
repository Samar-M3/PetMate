import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';

import 'animal_label_mapper.dart';

/// Default minimum confidence required to accept a pet image.
const double kDefaultPetValidationConfidenceThreshold = 0.65;

/// Minimum confidence for an animal label inside a cropped object region.
const double kDefaultRegionAnimalConfidenceThreshold = 0.70;

/// Minimum IoU or containment ratio to consider two bounding boxes the same object.
const double kOverlapIouThreshold = 0.45;
const double kOverlapContainmentThreshold = 0.70;

/// Stricter overlap thresholds when merging same-species animal detections.
const double kSameSpeciesIouThreshold = 0.20;
const double kSameSpeciesContainmentThreshold = 0.40;

final petImageValidationServiceProvider = Provider<PetImageValidationService>((
  ref,
) {
  final service = PetImageValidationService();
  ref.onDispose(service.dispose);
  return service;
});

enum PetImageValidationStatus {
  valid,
  mismatch,
  multipleAnimals,
  noLabels,
  blurryOrLowConfidence,
  unsupportedAnimal,
  processingError,
}

class DetectedLabelInfo {
  final String label;
  final double confidence;

  const DetectedLabelInfo({required this.label, required this.confidence});

  @override
  String toString() => '$label (${(confidence * 100).toStringAsFixed(1)}%)';
}

/// Represents a detected candidate object region and its classified labels.
class DetectedRegion {
  final ui.Rect boundingBox;
  final List<DetectedLabelInfo> labels;

  const DetectedRegion({
    required this.boundingBox,
    required this.labels,
  });
}

/// Represents a confirmed animal detection inside a region.
class _AnimalDetection {
  final String animalType;
  final double confidence;
  final ui.Rect boundingBox;

  const _AnimalDetection({
    required this.animalType,
    required this.confidence,
    required this.boundingBox,
  });
}

class PetImageValidationResult {
  final bool isValid;
  final PetImageValidationStatus status;
  final String selectedAnimalType;
  final String message;
  final double? matchedConfidence;
  final String? detectedOtherAnimal;
  final List<DetectedLabelInfo> labels;

  const PetImageValidationResult({
    required this.isValid,
    required this.status,
    required this.selectedAnimalType,
    required this.message,
    this.matchedConfidence,
    this.detectedOtherAnimal,
    this.labels = const [],
  });
}

/// On-device pet image validation service powered by Google ML Kit
/// Image Labeling and Object Detection.
class PetImageValidationService {
  final double confidenceThreshold;
  final double regionConfidenceThreshold;
  ImageLabeler? _labeler;
  ObjectDetector? _objectDetector;
  bool _isDisposed = false;

  PetImageValidationService({
    this.confidenceThreshold = kDefaultPetValidationConfidenceThreshold,
    this.regionConfidenceThreshold = kDefaultRegionAnimalConfidenceThreshold,
  });

  ImageLabeler _getOrCreateLabeler() {
    final internalThreshold = confidenceThreshold < 0.45
        ? confidenceThreshold
        : 0.45;
    return _labeler ??= ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: internalThreshold),
    );
  }

  ObjectDetector _getOrCreateObjectDetector() {
    return _objectDetector ??= ObjectDetector(
      options: ObjectDetectorOptions(
        mode: DetectionMode.single,
        classifyObjects: true,
        multipleObjects: true,
      ),
    );
  }

  /// Validates an image at [imageFile] (or [imageBytes] on web) against [selectedAnimalType].
  Future<PetImageValidationResult> validatePetImage({
    required File? imageFile,
    Uint8List? imageBytes,
    required String selectedAnimalType,
  }) async {
    if (_isDisposed) {
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.processingError,
        selectedAnimalType: selectedAnimalType,
        message: 'Image validation service is unavailable. Please try again.',
      );
    }

    if (!AnimalLabelMapper.isSupportedAnimalType(selectedAnimalType)) {
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.unsupportedAnimal,
        selectedAnimalType: selectedAnimalType,
        message:
            'Automatic photo verification is not supported for "$selectedAnimalType". Please select a supported animal type (such as Dog, Cat, Rabbit, or Bird).',
      );
    }

    if (kIsWeb) {
      if (imageBytes == null ||
          imageBytes.isEmpty ||
          !_hasValidImageHeader(imageBytes)) {
        return PetImageValidationResult(
          isValid: false,
          status: PetImageValidationStatus.processingError,
          selectedAnimalType: selectedAnimalType,
          message: 'Please select a valid image file (JPG, PNG, or WebP).',
        );
      }
      return PetImageValidationResult(
        isValid: true,
        status: PetImageValidationStatus.valid,
        selectedAnimalType: selectedAnimalType,
        message: 'Photo ready for upload (animal detection runs on mobile).',
      );
    }

    if (imageFile == null || !await imageFile.exists()) {
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.processingError,
        selectedAnimalType: selectedAnimalType,
        message: 'We could not read the selected image file. Please choose another photo.',
      );
    }

    try {
      final inputImage = InputImage.fromFilePath(imageFile.path);
      final labeler = _getOrCreateLabeler();
      final rawLabels = await labeler.processImage(inputImage);

      final wholeImageLabels = rawLabels
          .map(
            (l) => DetectedLabelInfo(label: l.label, confidence: l.confidence),
          )
          .toList();

      List<DetectedObject> detectedObjects = const [];
      try {
        final detector = _getOrCreateObjectDetector();
        detectedObjects = await detector.processImage(inputImage);
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[PetImageValidation] ObjectDetector fallback: $e');
        }
      }

      if (detectedObjects.length >= 2) {
        final bytes = imageBytes ?? await imageFile.readAsBytes();
        final decodedImage = await _decodeImage(bytes);
        if (decodedImage != null) {
          try {
            final imageSize = ui.Size(
              decodedImage.width.toDouble(),
              decodedImage.height.toDouble(),
            );
            final candidateBoxes = deduplicateBoxes(
              detectedObjects.map((o) => o.boundingBox).toList(),
              imageSize: imageSize,
            );

            if (candidateBoxes.length >= 2) {
              final regions = <DetectedRegion>[];
              for (final box in candidateBoxes.take(5)) {
                final cropLabels = await _labelCroppedRegion(
                  decodedImage,
                  box,
                  labeler,
                );
                regions.add(
                  DetectedRegion(boundingBox: box, labels: cropLabels),
                );
              }

              return evaluateDetections(
                wholeImageLabels: wholeImageLabels,
                regions: regions,
                selectedAnimalType: selectedAnimalType,
              );
            }
          } finally {
            decodedImage.dispose();
          }
        }
      }

      return evaluateLabels(
        labels: wholeImageLabels,
        selectedAnimalType: selectedAnimalType,
      );
    } catch (_) {
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.processingError,
        selectedAnimalType: selectedAnimalType,
        message:
            'We couldn\'t process this image. Please try another clear photo of your $selectedAnimalType.',
      );
    }
  }

  /// Evaluates both whole-image [wholeImageLabels] and per-region [regions]
  /// detections so non-animal objects (people, furniture, concrete slabs) are
  /// ignored while multiple actual animals are reliably rejected.
  @visibleForTesting
  PetImageValidationResult evaluateDetections({
    required List<DetectedLabelInfo> wholeImageLabels,
    required List<DetectedRegion> regions,
    required String selectedAnimalType,
  }) {
    if (!AnimalLabelMapper.isSupportedAnimalType(selectedAnimalType)) {
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.unsupportedAnimal,
        selectedAnimalType: selectedAnimalType,
        message:
            'Automatic photo verification is not supported for "$selectedAnimalType". Please select a supported animal type (such as Dog, Cat, Rabbit, or Bird).',
        labels: wholeImageLabels,
      );
    }

    final canonicalSelected =
        AnimalLabelMapper.canonicalAnimalType(selectedAnimalType) ??
            selectedAnimalType;

    final rawAnimalDetections = <_AnimalDetection>[];
    for (final region in regions) {
      final detected = _classifyRegionAnimal(region.labels, region.boundingBox);
      if (detected != null) {
        rawAnimalDetections.add(detected);
      }
    }

    final animalDetections = _deduplicateAnimalDetections(rawAnimalDetections);

    if (animalDetections.length >= 2) {
      final other = animalDetections
          .firstWhere(
            (d) => d.animalType != canonicalSelected,
            orElse: () => animalDetections.last,
          )
          .animalType;
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.multipleAnimals,
        selectedAnimalType: selectedAnimalType,
        detectedOtherAnimal: other,
        message:
            'Multiple animals detected. Please upload a photo showing only one animal.',
        labels: wholeImageLabels,
      );
    }

    if (animalDetections.length == 1) {
      final only = animalDetections.first;
      if (only.animalType == canonicalSelected) {
        return PetImageValidationResult(
          isValid: true,
          status: PetImageValidationStatus.valid,
          selectedAnimalType: selectedAnimalType,
          matchedConfidence: only.confidence,
          message: 'Photo verified as $selectedAnimalType.',
          labels: wholeImageLabels,
        );
      }

      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.mismatch,
        selectedAnimalType: selectedAnimalType,
        detectedOtherAnimal: only.animalType,
        message:
            'The selected animal type does not match the animal in your photo.',
        labels: wholeImageLabels,
      );
    }

    return evaluateLabels(
      labels: wholeImageLabels,
      selectedAnimalType: selectedAnimalType,
    );
  }

  /// Pure evaluation of extracted ML Kit [labels] against [selectedAnimalType].
  ///
  /// Exposed for deterministic unit testing without requiring native ML Kit bindings.
  @visibleForTesting
  PetImageValidationResult evaluateLabels({
    required List<DetectedLabelInfo> labels,
    required String selectedAnimalType,
  }) {
    if (!AnimalLabelMapper.isSupportedAnimalType(selectedAnimalType)) {
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.unsupportedAnimal,
        selectedAnimalType: selectedAnimalType,
        message:
            'Automatic photo verification is not supported for "$selectedAnimalType". Please select a supported animal type (such as Dog, Cat, Rabbit, or Bird).',
        labels: labels,
      );
    }

    if (labels.isEmpty) {
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.noLabels,
        selectedAnimalType: selectedAnimalType,
        message:
            'We couldn\'t identify your selected animal. Please upload a clearer photo.',
        labels: labels,
      );
    }

    final canonicalSelected =
        AnimalLabelMapper.canonicalAnimalType(selectedAnimalType) ??
        selectedAnimalType;

    double? highestSelectedConfidence;
    double? highestLowConfidenceMatch;
    final Map<String, double> detectedOtherAnimals = {};

    for (final item in labels) {
      if (AnimalLabelMapper.matchesAnimal(item.label, canonicalSelected)) {
        if (item.confidence >= confidenceThreshold) {
          if (highestSelectedConfidence == null ||
              item.confidence > highestSelectedConfidence) {
            highestSelectedConfidence = item.confidence;
          }
        } else {
          if (highestLowConfidenceMatch == null ||
              item.confidence > highestLowConfidenceMatch) {
            highestLowConfidenceMatch = item.confidence;
          }
        }
      } else {
        final otherType = AnimalLabelMapper.detectAnimalTypeFromLabel(
          item.label,
        );
        if (otherType != null &&
            otherType != canonicalSelected &&
            item.confidence >= confidenceThreshold) {
          final existing = detectedOtherAnimals[otherType];
          if (existing == null || item.confidence > existing) {
            detectedOtherAnimals[otherType] = item.confidence;
          }
        }
      }
    }

    // Whole-image labeling cannot count multiple animals of the same species,
    // and ML Kit's general labeler often emits a weaker secondary species label
    // (e.g. Dog 0.90 + Cat 0.67) for a single animal. Only treat whole-image
    // labels as multiple animals when both species are strongly confident and
    // close in score.
    if (highestSelectedConfidence != null && detectedOtherAnimals.isNotEmpty) {
      final topOther = detectedOtherAnimals.entries.reduce(
        (a, b) => a.value >= b.value ? a : b,
      );
      final isStrongSecondSpecies =
          highestSelectedConfidence >= 0.75 &&
          topOther.value >= 0.80 &&
          (highestSelectedConfidence - topOther.value).abs() <= 0.15;
      if (isStrongSecondSpecies) {
        return PetImageValidationResult(
          isValid: false,
          status: PetImageValidationStatus.multipleAnimals,
          selectedAnimalType: selectedAnimalType,
          matchedConfidence: highestSelectedConfidence,
          detectedOtherAnimal: topOther.key,
          message:
              'Multiple animals detected. Please upload a photo showing only one animal.',
          labels: labels,
        );
      }
    }

    if (highestSelectedConfidence != null) {
      return PetImageValidationResult(
        isValid: true,
        status: PetImageValidationStatus.valid,
        selectedAnimalType: selectedAnimalType,
        matchedConfidence: highestSelectedConfidence,
        message: 'Photo verified as $selectedAnimalType.',
        labels: labels,
      );
    }

    if (detectedOtherAnimals.isNotEmpty) {
      final topOther = detectedOtherAnimals.entries.reduce(
        (a, b) => a.value >= b.value ? a : b,
      );
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.mismatch,
        selectedAnimalType: selectedAnimalType,
        detectedOtherAnimal: topOther.key,
        message:
            'The selected animal type does not match the animal in your photo.',
        labels: labels,
      );
    }

    if (highestLowConfidenceMatch != null) {
      return PetImageValidationResult(
        isValid: false,
        status: PetImageValidationStatus.blurryOrLowConfidence,
        selectedAnimalType: selectedAnimalType,
        matchedConfidence: highestLowConfidenceMatch,
        message:
            'We couldn\'t identify your selected animal. Please upload a clearer photo.',
        labels: labels,
      );
    }

    return PetImageValidationResult(
      isValid: false,
      status: PetImageValidationStatus.mismatch,
      selectedAnimalType: selectedAnimalType,
      message:
          'We couldn\'t identify your selected animal. Please upload a clearer photo.',
      labels: labels,
    );
  }

  /// Removes tiny noise boxes (< 2% area), full-frame boxes (> 85% area when
  /// smaller boxes exist), and merges overlapping bounding boxes that represent
  /// the same object.
  @visibleForTesting
  static List<ui.Rect> deduplicateBoxes(
    List<ui.Rect> boxes, {
    required ui.Size imageSize,
  }) {
    final imageArea = imageSize.width * imageSize.height;
    var filtered = boxes.where((b) {
      if (b.width <= 0 || b.height <= 0) return false;
      if (imageArea > 0 && (b.width * b.height) / imageArea < 0.02) {
        return false;
      }
      return true;
    }).toList();

    if (imageArea > 0 && filtered.length > 1) {
      final nonFullFrame = filtered
          .where((b) => (b.width * b.height) / imageArea <= 0.85)
          .toList();
      if (nonFullFrame.isNotEmpty) {
        filtered = nonFullFrame;
      }
    }

    filtered.sort(
      (a, b) => (b.width * b.height).compareTo(a.width * a.height),
    );

    final kept = <ui.Rect>[];
    for (final box in filtered) {
      final overlapsExisting = kept.any(
        (existing) => _boxesOverlap(existing, box),
      );
      if (!overlapsExisting) {
        kept.add(box);
      }
    }
    return kept;
  }

  static bool _boxesOverlap(
    ui.Rect a,
    ui.Rect b, {
    double iouThreshold = kOverlapIouThreshold,
    double containmentThreshold = kOverlapContainmentThreshold,
  }) {
    final intersection = a.intersect(b);
    if (intersection.width <= 0 || intersection.height <= 0) return false;
    final interArea = intersection.width * intersection.height;
    final areaA = a.width * a.height;
    final areaB = b.width * b.height;
    final unionArea = areaA + areaB - interArea;
    final minArea = math.min(areaA, areaB);

    final iou = unionArea > 0 ? interArea / unionArea : 0.0;
    final containment = minArea > 0 ? interArea / minArea : 0.0;

    return iou >= iouThreshold || containment >= containmentThreshold;
  }

  _AnimalDetection? _classifyRegionAnimal(
    List<DetectedLabelInfo> labels,
    ui.Rect boundingBox,
  ) {
    String? bestType;
    double bestConfidence = 0.0;

    for (final item in labels) {
      final type = AnimalLabelMapper.detectAnimalTypeFromLabel(item.label);
      if (type != null &&
          item.confidence >= regionConfidenceThreshold &&
          item.confidence > bestConfidence) {
        bestType = type;
        bestConfidence = item.confidence;
      }
    }

    if (bestType == null) return null;
    return _AnimalDetection(
      animalType: bestType,
      confidence: bestConfidence,
      boundingBox: boundingBox,
    );
  }

  List<_AnimalDetection> _deduplicateAnimalDetections(
    List<_AnimalDetection> detections,
  ) {
    final sorted = List<_AnimalDetection>.from(detections)
      ..sort((a, b) => b.confidence.compareTo(a.confidence));

    final kept = <_AnimalDetection>[];
    for (final det in sorted) {
      final duplicate = kept.any(
        (existing) =>
            existing.animalType == det.animalType &&
            _boxesOverlap(
              existing.boundingBox,
              det.boundingBox,
              iouThreshold: kSameSpeciesIouThreshold,
              containmentThreshold: kSameSpeciesContainmentThreshold,
            ),
      );
      if (!duplicate) {
        kept.add(det);
      }
    }
    return kept;
  }

  Future<ui.Image?> _decodeImage(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  Future<List<DetectedLabelInfo>> _labelCroppedRegion(
    ui.Image source,
    ui.Rect box,
    ImageLabeler labeler,
  ) async {
    File? tempFile;
    try {
      final srcW = source.width.toDouble();
      final srcH = source.height.toDouble();
      final padX = box.width * 0.08;
      final padY = box.height * 0.08;

      final left = math.max(0.0, box.left - padX);
      final top = math.max(0.0, box.top - padY);
      final right = math.min(srcW, box.right + padX);
      final bottom = math.min(srcH, box.bottom + padY);
      final cropW = (right - left).round();
      final cropH = (bottom - top).round();
      if (cropW <= 10 || cropH <= 10) return const [];

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawImageRect(
        source,
        ui.Rect.fromLTWH(left, top, right - left, bottom - top),
        ui.Rect.fromLTWH(0, 0, cropW.toDouble(), cropH.toDouble()),
        ui.Paint(),
      );
      final picture = recorder.endRecording();
      final croppedImage = await picture.toImage(cropW, cropH);
      final byteData = await croppedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      croppedImage.dispose();
      picture.dispose();

      if (byteData == null) return const [];

      final tempPath =
          '${Directory.systemTemp.path}${Platform.pathSeparator}petmate_crop_${DateTime.now().microsecondsSinceEpoch}.png';
      tempFile = File(tempPath);
      await tempFile.writeAsBytes(byteData.buffer.asUint8List());

      final cropInput = InputImage.fromFilePath(tempFile.path);
      final labels = await labeler.processImage(cropInput);
      return labels
          .map(
            (l) => DetectedLabelInfo(
              label: l.label,
              confidence: l.confidence,
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    } finally {
      if (tempFile != null) {
        try {
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
        } catch (_) {}
      }
    }
  }

  static bool _hasValidImageHeader(Uint8List bytes) {
    if (bytes.length < 4) return false;
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) return true;
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    if (bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38) {
      return true;
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    return false;
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await _labeler?.close();
    await _objectDetector?.close();
    _labeler = null;
    _objectDetector = null;
  }
}
