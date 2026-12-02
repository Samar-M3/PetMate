import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:petmatee/core/services/pet_image_validation_service.dart';

void main() {
  late PetImageValidationService service;

  setUp(() {
    service = PetImageValidationService();
  });

  tearDown(() async {
    await service.dispose();
  });

  group('PetImageValidationService.evaluateLabels', () {
    test('accepts Dog image when Dog is selected with sufficient confidence', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Dog',
        labels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.92),
          DetectedLabelInfo(label: 'Mammal', confidence: 0.88),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.status, PetImageValidationStatus.valid);
    });

    test('rejects Cat image when Dog is selected', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Dog',
        labels: const [
          DetectedLabelInfo(label: 'Cat', confidence: 0.91),
          DetectedLabelInfo(label: 'Kitten', confidence: 0.80),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.mismatch);
      expect(result.detectedOtherAnimal, 'Cat');
      expect(
        result.message,
        'The selected animal type does not match the animal in your photo.',
      );
    });

    test('rejects Human image when Dog is selected', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Dog',
        labels: const [
          DetectedLabelInfo(label: 'Person', confidence: 0.95),
          DetectedLabelInfo(label: 'Smile', confidence: 0.85),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.mismatch);
      expect(
        result.message,
        "We couldn't identify your selected animal. Please upload a clearer photo.",
      );
    });

    test('rejects Car or Landscape image when Dog is selected', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Dog',
        labels: const [
          DetectedLabelInfo(label: 'Car', confidence: 0.93),
          DetectedLabelInfo(label: 'Vehicle', confidence: 0.90),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.mismatch);
    });

    test('accepts Cat image when Cat is selected (case-insensitive)', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'CAT',
        labels: const [
          DetectedLabelInfo(label: 'Tabby', confidence: 0.78),
          DetectedLabelInfo(label: 'Cat', confidence: 0.89),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.status, PetImageValidationStatus.valid);
    });

    test('rejects Dog image when Cat is selected', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Cat',
        labels: const [
          DetectedLabelInfo(label: 'Puppy', confidence: 0.87),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.mismatch);
      expect(result.detectedOtherAnimal, 'Dog');
    });

    test('rejects blurry/low-confidence image instead of accepting', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Dog',
        labels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.52),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.blurryOrLowConfidence);
      expect(
        result.message,
        "We couldn't identify your selected animal. Please upload a clearer photo.",
      );
    });

    test('rejects empty labels (unrecognizable / very blurry)', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Dog',
        labels: const [],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.noLabels);
      expect(
        result.message,
        "We couldn't identify your selected animal. Please upload a clearer photo.",
      );
    });

    test('rejects generic Animal/Pet label without specific species match', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Dog',
        labels: const [
          DetectedLabelInfo(label: 'Animal', confidence: 0.90),
          DetectedLabelInfo(label: 'Pet', confidence: 0.85),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.mismatch);
    });

    test('ignores weak secondary species label in whole-image fallback when Dog is dominant', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Dog',
        labels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.90),
          DetectedLabelInfo(label: 'Cat', confidence: 0.68),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.status, PetImageValidationStatus.valid);
    });

    test('rejects multiple distinct animals in one photo', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Dog',
        labels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.88),
          DetectedLabelInfo(label: 'Cat', confidence: 0.82),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.multipleAnimals);
      expect(
        result.message,
        'Multiple animals detected. Please upload a photo showing only one animal.',
      );
    });

    test('explicitly handles unsupported animal type', () {
      final result = service.evaluateLabels(
        selectedAnimalType: 'Other',
        labels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.90),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.unsupportedAnimal);
    });
  });

  group('PetImageValidationService.evaluateDetections (all scenarios)', () {
    test('1. One dog alone -> ACCEPT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.94),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(50, 50, 300, 400),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.92)],
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.status, PetImageValidationStatus.valid);
    });

    test('2. One dog with a person -> ACCEPT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.88),
          DetectedLabelInfo(label: 'Person', confidence: 0.91),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(20, 40, 220, 450),
            labels: [
              DetectedLabelInfo(label: 'Person', confidence: 0.93),
              DetectedLabelInfo(label: 'Smile', confidence: 0.82),
            ],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(260, 180, 200, 280),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.89)],
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.status, PetImageValidationStatus.valid);
    });

    test('3. One dog on a concrete slab -> ACCEPT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.90),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(100, 80, 250, 300),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.90)],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(0, 350, 500, 150),
            labels: [
              DetectedLabelInfo(label: 'Concrete', confidence: 0.84),
              DetectedLabelInfo(label: 'Flooring', confidence: 0.76),
            ],
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.status, PetImageValidationStatus.valid);
    });

    test('4. One dog on a sofa -> ACCEPT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.87),
          DetectedLabelInfo(label: 'Couch', confidence: 0.85),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(120, 120, 220, 220),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.86)],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(10, 180, 480, 280),
            labels: [
              DetectedLabelInfo(label: 'Furniture', confidence: 0.90),
              DetectedLabelInfo(label: 'Couch', confidence: 0.88),
            ],
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.status, PetImageValidationStatus.valid);
    });

    test('5. One dog outdoors -> ACCEPT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.91),
          DetectedLabelInfo(label: 'Grass', confidence: 0.88),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(140, 150, 210, 260),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.91)],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(0, 0, 140, 300),
            labels: [DetectedLabelInfo(label: 'Tree', confidence: 0.85)],
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.status, PetImageValidationStatus.valid);
    });

    test('6. Two dogs together -> REJECT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.95),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(20, 100, 200, 260),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.90)],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(260, 110, 200, 260),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.88)],
          ),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.multipleAnimals);
      expect(
        result.message,
        'Multiple animals detected. Please upload a photo showing only one animal.',
      );
    });

    test('7. Three dogs together -> REJECT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.96),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(10, 100, 140, 220),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.89)],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(170, 100, 140, 220),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.87)],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(330, 100, 140, 220),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.85)],
          ),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.multipleAnimals);
    });

    test('8. One dog and one cat -> REJECT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.88),
          DetectedLabelInfo(label: 'Cat', confidence: 0.83),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(20, 100, 200, 260),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.88)],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(260, 140, 160, 200),
            labels: [DetectedLabelInfo(label: 'Cat', confidence: 0.84)],
          ),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.multipleAnimals);
    });

    test('9. A cat when Dog is selected -> REJECT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Cat', confidence: 0.91),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(100, 100, 220, 260),
            labels: [DetectedLabelInfo(label: 'Cat', confidence: 0.90)],
          ),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.status, PetImageValidationStatus.mismatch);
      expect(
        result.message,
        'The selected animal type does not match the animal in your photo.',
      );
    });

    test('10. Photo containing only a person or objects -> REJECT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Person', confidence: 0.94),
          DetectedLabelInfo(label: 'Chair', confidence: 0.80),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(50, 50, 220, 400),
            labels: [DetectedLabelInfo(label: 'Person', confidence: 0.94)],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(300, 200, 150, 200),
            labels: [DetectedLabelInfo(label: 'Chair', confidence: 0.82)],
          ),
        ],
      );

      expect(result.isValid, isFalse);
      expect(
        result.message,
        "We couldn't identify your selected animal. Please upload a clearer photo.",
      );
    });

    test('deduplicates overlapping boxes for the same dog -> ACCEPT', () {
      final result = service.evaluateDetections(
        selectedAnimalType: 'Dog',
        wholeImageLabels: const [
          DetectedLabelInfo(label: 'Dog', confidence: 0.93),
        ],
        regions: const [
          DetectedRegion(
            boundingBox: Rect.fromLTWH(100, 100, 240, 300),
            labels: [DetectedLabelInfo(label: 'Dog', confidence: 0.93)],
          ),
          DetectedRegion(
            boundingBox: Rect.fromLTWH(115, 110, 210, 270),
            labels: [DetectedLabelInfo(label: 'Puppy', confidence: 0.85)],
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.status, PetImageValidationStatus.valid);
    });

    test('deduplicateBoxes removes tiny noise and merges overlapping boxes', () {
      final kept = PetImageValidationService.deduplicateBoxes(
        const [
          Rect.fromLTWH(100, 100, 240, 300), // main box
          Rect.fromLTWH(110, 110, 220, 280), // overlapping duplicate
          Rect.fromLTWH(10, 10, 15, 15), // tiny noise (<2% area)
          Rect.fromLTWH(400, 100, 200, 250), // distinct second box
        ],
        imageSize: const Size(800, 600),
      );

      expect(kept.length, 2);
    });
  });
}
