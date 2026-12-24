// lib/src/features/agent/logic/label_codec.dart
//
// 밖에서 들어온 라벨(에이전트, 예측 결과 가져오기) ↔ 앱 라벨 모델.
// 형식(모드별):
//   단일 분류   {"class": "cat"}
//   다중 분류   {"classes": ["cat", "dog"]}
//   교차 분류   {"relation": "same"}            (항목 = 데이터 쌍, id는 pairId)
//   바운딩 박스 {"boxes": [{"class", "x", "y", "w", "h"}]}  (이미지 크기 대비 0~1, x·y는 왼쪽 위)
//   폴리곤     {"polygons": [{"class", "points": [[x, y], ...]}]}  (꼭짓점 3개 이상, 0~1)
//   키포인트   {"instances": [{"points": [{"name", "x", "y", "visible"?}]}]}  (name = 프로젝트 클래스, 0~1)
//   텍스트 구간 {"spans": [{"class", "text", "occurrence"?} 또는 {"class", "start", "end"}]}  (글자 위치, end 미포함)
//   시계열 구간 {"spans": [{"class", "start", "end"}]}  (샘플 위치, end 미포함)
// 클래스는 프로젝트 클래스 목록에 있어야 합니다. 세그멘테이션은 아직 받지 않습니다.
// 종류별 변환은 agent_mode_codecs.dart(Strategy)에 있고, 이 파일은 공통 검사와 진입점입니다.
import '../../../core/models/data/data_info.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../core/logic/cross_pairing.dart';
import 'agent_mode_codecs.dart';

/// 라벨을 받을 수 없을 때(사람·에이전트에게 그대로 보여 줄 문장).
class AgentToolError implements Exception {
  final String message;
  const AgentToolError(this.message);
  @override
  String toString() => message;
}

/// 에이전트에게 알려 주는 라벨 형식(브릿지의 LABEL_FORMATS와 같은 내용).
String agentLabelFormat(LabelingMode mode) => agentCodecOf(mode).format;

bool agentSupportsMode(LabelingMode mode) => agentCodecOf(mode).supported;

/// 라벨 하나를 만들 때 종류별 변환이 함께 쓰는 값과 검사.
class AgentLabelContext {
  final Project project;
  final String itemId;

  /// 데이터 파일 경로(데스크톱)
  final String? path;

  /// 교차 분류의 쌍
  final CrossDataPair? pair;

  /// 텍스트 구간 모드에서 항목 내용
  final String? text;
  final DateTime now;

  AgentLabelContext({required this.project, required this.itemId, this.path, this.pair, this.text, DateTime? now}) : now = now ?? DateTime.now();

  /// 프로젝트 클래스 이름인지 검사하고 돌려줍니다.
  String cls(Object? v, String field) {
    if (v is! String || v.isEmpty) throw AgentToolError('"$field" must be a class name.');
    if (!project.classes.contains(v)) throw AgentToolError('"$v" is not a class of this project. Classes: ${project.classes.join(', ')}');
    return v;
  }

  /// 선택 항목 "tags": 프로젝트 태그 목록에 있는 이름만 받습니다.
  List<String> tags(Map raw) {
    final tags = readTags(raw['tags']);
    for (final t in tags) {
      if (!project.tags.contains(t)) throw AgentToolError('Unknown tag "$t". Use one of: ${project.tags.join(', ')}.');
    }
    return tags;
  }

  /// 이미지 안 좌표(0~1)인지
  static void check(double x, double y) {
    if (!x.isFinite || !y.isFinite || x < -0.01 || y < -0.01 || x > 1.01 || y > 1.01) {
      throw const AgentToolError('Coordinates are fractions of the image size (0 to 1); this point is outside the image.');
    }
  }

  /// [x, y] 한 점
  NormPoint point(Object? p) {
    final n = NormPoint.fromJson(p) ?? (throw const AgentToolError('Each point must be [x, y].'));
    check(n.x, n.y);
    return NormPoint.clamped(n.x, n.y);
  }
}

/// 한 프로젝트의 라벨 변환 진입점(Facade). 종류별 규칙은 [agentCodecOf].
class LabelCodec {
  final Project project;
  final Map<String, DataInfo> infos;

  /// 교차 분류의 쌍(pairId → 쌍)
  final Map<String, CrossDataPair> pairs;

  LabelCodec(this.project)
    : infos = {for (final d in project.dataInfos) d.id: d},
      pairs = project.mode == LabelingMode.crossClassification
          ? {
              for (final c in generateCrossPairs([for (final d in project.dataInfos) d.id])) c.pairId: c,
            }
          : const {};

  /// 이 프로젝트에 있는 항목 id인지(교차 분류는 pairId).
  bool hasItem(String itemId) => project.mode == LabelingMode.crossClassification ? pairs.containsKey(itemId) : infos.containsKey(itemId);

  /// [text]: 텍스트 구간 모드에서 항목 내용(있으면 "text"로 준 구간의 위치를 찾고, 위치를 검사합니다).
  LabelModel build(String itemId, Map<String, dynamic> j, {String? text}) {
    if (project.mode != LabelingMode.crossClassification && !infos.containsKey(itemId)) throw AgentToolError('No item "$itemId" in this project.');
    final c = AgentLabelContext(project: project, itemId: itemId, path: infos[itemId]?.filePath, pair: pairs[itemId], text: text);
    return agentCodecOf(project.mode).build(c, j);
  }

  /// 저장된 라벨 → 밖으로 보이는 형식.
  static Object? toAgent(LabelModel? m) {
    if (m == null || !m.isLabeled) return null;
    return agentCodecOf(m.mode).encodeAny(m);
  }
}
