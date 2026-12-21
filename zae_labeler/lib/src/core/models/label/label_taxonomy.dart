// lib/src/core/models/label/label_taxonomy.dart
//
// 라벨링 종류를 세 축으로 설명합니다. 저장 형식은 그대로 [LabelingMode] 이름을 쓰고,
// 화면·내보내기·새 기능은 이 설명을 보고 동작합니다.
//
//   대상(target)        무엇에 붙이나   데이터 전체 · 데이터 쌍 · 영역 · 구간
//   모양(shape)         어떤 표시인가   (없음) · 마스크 · 박스 · 다각형 · 점 · 텍스트 구간 · 시간 구간
//   클래스 방식(classes) 표시 하나에 클래스를 몇 개   하나만(multi-class) · 여러 개(multi-label) · 있다/없다(binary)
//
// 예) 다중 분류 = 데이터 전체 × 여러 개, 이진 세그멘테이션 = 영역(마스크) × 있다/없다
import 'label_types.dart';

/// 무엇에 라벨을 붙이나
enum LabelTarget {
  /// 데이터 하나 전체
  item,

  /// 데이터 두 개의 관계
  pair,

  /// 이미지 안의 영역
  region,

  /// 텍스트·시계열의 연속 구간
  span,
}

/// 표시 모양
enum LabelShape { none, mask, box, polygon, point, textRange, timeRange }

/// 표시 하나에 고르는 클래스 수
enum ClassCardinality {
  /// 여러 클래스 중 하나만(배타적, multi-class)
  exclusive,

  /// 여러 개 동시에(multi-label)
  multiLabel,

  /// 클래스 하나가 있다/없다(binary)
  binary,
}

extension ClassCardinalityX on ClassCardinality {
  /// 내보내기 등에 쓰는 표준 이름
  String get standardName => switch (this) {
    ClassCardinality.exclusive => 'multi_class',
    ClassCardinality.multiLabel => 'multi_label',
    ClassCardinality.binary => 'binary',
  };
}

/// 프로젝트를 만들 때 고르는 "무엇에 붙이나" 단위(대상 × 모양)
enum LabelKind {
  item(LabelTarget.item, LabelShape.none),
  pair(LabelTarget.pair, LabelShape.none),
  mask(LabelTarget.region, LabelShape.mask),
  box(LabelTarget.region, LabelShape.box),
  polygon(LabelTarget.region, LabelShape.polygon),
  point(LabelTarget.region, LabelShape.point),
  textSpan(LabelTarget.span, LabelShape.textRange),
  timeSpan(LabelTarget.span, LabelShape.timeRange);

  final LabelTarget target;
  final LabelShape shape;
  const LabelKind(this.target, this.shape);

  /// 이 종류에서 고를 수 있는 모드(첫 번째가 기본)
  List<LabelingMode> get modes => [
    for (final m in LabelingMode.values)
      if (m.taxonomy.kind == this) m,
  ];

  /// 클래스 방식을 고를 수 있는지
  bool get hasCardinalityChoice => modes.length > 1;
}

/// 한 라벨링 모드의 세 축 설명
class LabelTaxonomy {
  final LabelKind kind;
  final ClassCardinality classes;

  /// 표시(박스·구간 등)마다 클래스 외에 속성 태그를 여러 개 붙일 수 있는지
  final bool attributes;

  const LabelTaxonomy(this.kind, this.classes, {this.attributes = false});

  LabelTarget get target => kind.target;
  LabelShape get shape => kind.shape;

  /// 데이터 하나에 표시를 여러 개 둘 수 있는지(영역·구간)
  bool get multiInstance => target == LabelTarget.region || target == LabelTarget.span;

  Map<String, String> toJson() => {'target': target.name, 'shape': shape.name, 'classes': classes.standardName};
}

extension LabelingModeTaxonomy on LabelingMode {
  LabelTaxonomy get taxonomy => switch (this) {
    LabelingMode.singleClassification => const LabelTaxonomy(LabelKind.item, ClassCardinality.exclusive),
    LabelingMode.multiClassification => const LabelTaxonomy(LabelKind.item, ClassCardinality.multiLabel),
    LabelingMode.crossClassification => const LabelTaxonomy(LabelKind.pair, ClassCardinality.exclusive),
    LabelingMode.multiClassSegmentation => const LabelTaxonomy(LabelKind.mask, ClassCardinality.exclusive),
    LabelingMode.singleClassSegmentation => const LabelTaxonomy(LabelKind.mask, ClassCardinality.binary),
    LabelingMode.boundingBox => const LabelTaxonomy(LabelKind.box, ClassCardinality.exclusive, attributes: true),
    LabelingMode.polygon => const LabelTaxonomy(LabelKind.polygon, ClassCardinality.exclusive, attributes: true),
    LabelingMode.keypoint => const LabelTaxonomy(LabelKind.point, ClassCardinality.exclusive),
    LabelingMode.textSpan => const LabelTaxonomy(LabelKind.textSpan, ClassCardinality.exclusive, attributes: true),
    LabelingMode.timeSeriesSpan => const LabelTaxonomy(LabelKind.timeSpan, ClassCardinality.exclusive, attributes: true),
  };
}

/// 종류와 클래스 방식으로 모드 찾기(없으면 그 종류의 기본 모드)
LabelingMode modeFor(LabelKind kind, ClassCardinality classes) {
  final modes = kind.modes;
  return modes.firstWhere((m) => m.taxonomy.classes == classes, orElse: () => modes.first);
}
