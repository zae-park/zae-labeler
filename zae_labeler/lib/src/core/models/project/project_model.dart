// lib/src/models/project_model.dart  (또는 이동: lib/src/core/models/project/project_model.dart)
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:zae_labeler/src/core/models/data/data_info.dart';

// ✅ label_model은 아직 core로 안 옮겼으므로 기존 경로 그대로 유지
import '../label/label_model.dart';
import 'project_review.dart';

export 'project_review.dart';

/// 프로젝트 도메인 엔티티(순수 객체).
/// - 저장소/뷰모델/페이지에 의존하지 않음 (ChangeNotifier 제거)
/// - 모든 필드는 불변(final), 상태 변경은 copyWith로만 수행
/// - JSON 직렬화/역직렬화만 담당
class Project {
  final String id; // 프로젝트 고유 ID
  final String name; // 프로젝트 이름
  final LabelingMode mode; // 라벨링 모드 (label_model에서 제공)
  final List<String> classes; // 프로젝트에서 사용하는 클래스 목록

  /// 표시(상자·다각형·구간)에 붙일 수 있는 태그 목록. 비어 있으면 태그를 쓰지 않음.
  final List<String> tags;
  final List<DataInfo> dataInfos; // 데이터 경로/메타 정보 (웹/네이티브 공용 구조)
  final List<LabelModel> labels; // 라벨 데이터 (보관만 함. 가공/검증/변환은 UseCase/VM에서)
  final ProjectReview review; // 검수 표시(확인/수정 필요)

  /// 공동 작업 이중 라벨링 비율(0~100%). 고른 비율만큼의 항목은 두 사람이 서로의 라벨을 보지 않고 따로 라벨링합니다.
  final int doubleCheck;

  /// 공동 작업 항목 배정 대상 멤버 uid(순서 있음). 비어 있으면 배정하지 않습니다.
  final List<String> assignees;

  /// 개인 프로젝트 데이터 파일을 내 Google Drive에 자동 보관합니다(웹). 다른 기기에서 열면 받으라고 안내합니다.
  final bool driveBackup;

  const Project({
    required this.id,
    required this.name,
    required this.mode,
    required this.classes,
    this.tags = const [],
    this.dataInfos = const [],
    this.labels = const [],
    this.review = ProjectReview.empty,
    this.doubleCheck = 0,
    this.assignees = const [],
    this.driveBackup = false,
  });

  static int _hash(String s) {
    var h = 0x811c9dc5;
    for (final c in utf8.encode(s)) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h;
  }

  /// 이 항목을 맡은 멤버 uid. 배정하지 않으면 비어 있습니다.
  /// 이중 라벨링 표본은 다음 멤버가 한 명 더 맡습니다(멤버가 둘 이상일 때).
  List<String> assigneesOf(String itemId) {
    if (assignees.isEmpty) return const [];
    final first = _hash('as:$itemId') % assignees.length;
    final out = [assignees[first]];
    if (assignees.length > 1 && isCheckItem(itemId)) out.add(assignees[(first + 1) % assignees.length]);
    return out;
  }

  /// [uid]가 이 항목을 맡았는지. 배정하지 않은 프로젝트는 항상 false.
  bool isAssignedTo(String itemId, String? uid) => uid != null && assigneesOf(itemId).contains(uid);

  /// 이 항목이 이중 라벨링 표본인지(항목 id로 정해져 기기와 상관없이 같음)
  bool isCheckItem(String itemId) {
    if (doubleCheck <= 0) return false;
    if (doubleCheck >= 100) return true;
    return _hash('qa:$itemId') % 100 < doubleCheck;
  }

  /// 테스트/초기화용 빈 프로젝트
  factory Project.empty() => const Project(id: 'empty', name: '', mode: LabelingMode.singleClassification, classes: <String>[]);

  /// 불변 객체 갱신 (얕은 복사)
  Project copyWith({
    String? id,
    String? name,
    LabelingMode? mode,
    List<String>? classes,
    List<String>? tags,
    List<DataInfo>? dataInfos,
    List<LabelModel>? labels,
    ProjectReview? review,
    int? doubleCheck,
    List<String>? assignees,
    bool? driveBackup,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      mode: mode ?? this.mode,
      classes: classes ?? List<String>.unmodifiable(this.classes),
      tags: tags ?? this.tags,
      dataInfos: dataInfos ?? List<DataInfo>.unmodifiable(this.dataInfos),
      labels: labels ?? List<LabelModel>.unmodifiable(this.labels),
      review: review ?? this.review,
      doubleCheck: doubleCheck ?? this.doubleCheck,
      assignees: assignees ?? this.assignees,
      driveBackup: driveBackup ?? this.driveBackup,
    );
  }

  /// JSON → Project (라벨 키: 'label' | 'labels' 모두 허용)
  factory Project.fromJson(Map<String, dynamic> json) {
    final modeStr = json['mode'];
    late final LabelingMode resolvedMode;

    try {
      resolvedMode = LabelingMode.values.byName(modeStr);
    } catch (_) {
      debugPrint("⚠️ Invalid labeling mode: $modeStr → fallback to singleClassification");
      resolvedMode = LabelingMode.singleClassification;
    }

    // labels: 'label' or 'labels' 키 허용
    final dynamic labelsRaw = json['label'] ?? json['labels'];

    return Project(
      id: json['id'] as String,
      name: json['name'] as String,
      mode: resolvedMode,
      classes: List<String>.from(json['classes'] ?? const []),
      tags: readTags(json['tags']),
      dataInfos: (json['dataInfos'] as List?)?.map((e) => DataInfo.fromJson(e as Map<String, dynamic>)).toList().cast<DataInfo>() ?? const <DataInfo>[],
      labels: (labelsRaw as List?)?.map((e) => LabelModelConverter.fromJson(resolvedMode, e)).toList().cast<LabelModel>() ?? const <LabelModel>[],
      review: ProjectReview.fromJson(json['review']),
      doubleCheck: switch (json['qa']) {
        {'double_check': final num n} => n.toInt().clamp(0, 100),
        _ => 0,
      },
      assignees: switch (json['qa']) {
        {'assign': final List a} => [
          for (final u in a)
            if (u is String && u.isNotEmpty) u,
        ],
        _ => const [],
      },
      driveBackup: json['drive_backup'] == true,
    );
  }

  /// Project → JSON
  /// - includeLabels=false면 라벨은 제외 (목록 전송/목록 캐시 등에 유용)
  Map<String, dynamic> toJson({bool includeLabels = true}) {
    final map = <String, dynamic>{
      'id': id,
      'name': name,
      'mode': mode.name,
      'classes': classes,
      if (tags.isNotEmpty) 'tags': tags,
      'dataInfos': dataInfos.map((e) => e.toJson()).toList(),
      if (!review.isEmpty) 'review': review.toJson(),
      if (driveBackup) 'drive_backup': true,
      if (doubleCheck > 0 || assignees.isNotEmpty) 'qa': {if (doubleCheck > 0) 'double_check': doubleCheck, if (assignees.isNotEmpty) 'assign': assignees},
    };

    if (includeLabels) {
      map['label'] = labels.map(LabelModelConverter.wrap).toList();
    }
    return map;
  }

  String toJsonString({bool includeLabels = true}) => jsonEncode(toJson(includeLabels: includeLabels));
}
