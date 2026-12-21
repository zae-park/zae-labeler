// core/models/label/label_types.dart

/*
이 파일은 라벨링 모드를 정의하는 열거형과 매핑을 포함합니다..
*/

/// ✅ 라벨링 모드 열거형 (Labeling Mode Enum)
/// - 프로젝트와 라벨링 작업에서 사용되는 주요 모드를 정의함.
///
/// 📌 **LabelingMode 종류**
/// ```dart
/// LabelingMode.singleClassification  // 단일 분류
/// LabelingMode.multiClassification   // 다중 분류
/// LabelingMode.segmentation          // 세그멘테이션
/// ```
///
/// 📌 **예제 코드**
/// ```dart
/// LabelingMode mode = LabelingMode.singleClassification;
/// print(mode.toString());  // "LabelingMode.singleClassification"
/// ```
enum LabelingMode {
  singleClassification,
  multiClassification,
  crossClassification,
  singleClassSegmentation,
  multiClassSegmentation,

  /// 객체 탐지: 이미지 위에 클래스가 붙은 사각형
  boundingBox,

  /// 인스턴스 세그멘테이션: 클래스가 붙은 다각형
  polygon,

  /// 자세·랜드마크: 객체마다 이름 붙은 점들(클래스 = 키포인트 이름)
  keypoint,

  /// 텍스트 구간(개체명): 텍스트에서 구간을 골라 클래스를 붙임
  textSpan,

  /// 시계열 구간: 그래프에서 시간(샘플 번호) 범위를 골라 클래스를 붙임
  timeSeriesSpan;

  /// 새 프로젝트에서 이 모드를 고를 때 미리 채워 두는 예시 클래스. 사용자가 바로 고쳐 쓰라는 뜻입니다.
  List<String> get defaultClasses => switch (this) {
    LabelingMode.singleClassification => const ['cat', 'dog', 'other'],
    LabelingMode.multiClassification => const ['outdoor', 'night', 'blurry'],
    LabelingMode.crossClassification => const ['same', 'different'],
    LabelingMode.singleClassSegmentation => const ['object'],
    LabelingMode.multiClassSegmentation => const ['road', 'building', 'sky'],
    LabelingMode.boundingBox => const ['person', 'car'],
    LabelingMode.polygon => const ['building', 'tree'],
    LabelingMode.keypoint => const ['nose', 'left_eye', 'right_eye', 'left_shoulder', 'right_shoulder'],
    LabelingMode.textSpan => const ['PER', 'ORG', 'LOC'],
    LabelingMode.timeSeriesSpan => const ['normal', 'anomaly'],
  };

  String get displayName {
    switch (this) {
      case LabelingMode.singleClassification:
        return 'Single Classification';
      case LabelingMode.multiClassification:
        return 'Multi Classification';
      case LabelingMode.crossClassification:
        return 'Cross Classification';
      case LabelingMode.singleClassSegmentation:
        return 'Segmentation (Binary)';
      case LabelingMode.multiClassSegmentation:
        return 'Segmentation (Multi-Class)';
      case LabelingMode.boundingBox:
        return 'Bounding Box';
      case LabelingMode.polygon:
        return 'Polygon';
      case LabelingMode.keypoint:
        return 'Keypoint';
      case LabelingMode.textSpan:
        return 'Text Span';
      case LabelingMode.timeSeriesSpan:
        return 'Time Series Span';
    }
  }
}

/// 라벨 상태가 공용
enum LabelStatus { complete, warning, incomplete }
