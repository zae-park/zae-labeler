// test/features/label/text_span_test.dart
//
// 텍스트 파일·텍스트 구간(NER) 모드: 모델, 텍스트 디코딩, VM 편집, 코덱(에이전트·자동 라벨), 내보내기, 예측 가져오기.
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/agent/logic/label_codec.dart';
import 'package:zae_labeler/src/features/agent/logic/agent_tool_handler.dart' show AgentToolError;
import 'package:zae_labeler/src/features/autolabel/logic/claude_labeler.dart';
import 'package:zae_labeler/src/features/data/services/unified_data_decoder.dart';
import 'package:zae_labeler/src/features/label/export/label_exporter.dart';
import 'package:zae_labeler/src/features/label/repository/label_repository.dart';
import 'package:zae_labeler/src/features/label/use_cases/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/features/label/view_models/text_span_labeling_view_model.dart';
import 'package:zae_labeler/src/features/project/repository/project_repository.dart';
import 'package:zae_labeler/src/features/review/logic/prediction_import.dart';

import '../../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 1, 1);
const _doc0 = 'Alice met Bob in Seoul. Bob works at Acme.';
const _doc1 = '둘째 문서';

Project _project([List<String> classes = const ['PER', 'LOC', 'ORG']]) => Project(
  id: 'p',
  name: 'P',
  mode: LabelingMode.textSpan,
  classes: classes,
  dataInfos: [
    DataInfo(id: 'd0', fileName: 'a.txt', base64Content: base64Encode(utf8.encode(_doc0))),
    DataInfo(id: 'd1', fileName: 'b.md', base64Content: base64Encode(utf8.encode(_doc1))),
  ],
);

void main() {
  group('모델', () {
    test('저장·복원, "label" 키도 읽고, 잘못된 구간은 버림', () {
      final m = TextSpanLabelModel(
        dataId: 'd0',
        labeledAt: _t,
        label: const [EntitySpan(start: 0, end: 5, classLabel: 'PER', text: 'Alice')],
      );
      expect(m.toPayloadJson(), {
        'spans': [
          {'start': 0, 'end': 5, 'class': 'PER', 'text': 'Alice'},
        ],
      });
      final back = TextSpanLabelModel.fromPayloadJson(
        dataId: 'd0',
        labeledAt: _t,
        payload: {
          'spans': [
            {'start': 10, 'end': 13, 'label': 'PER'},
            {'start': 0, 'end': 5, 'class': 'PER'},
            {'start': 4, 'end': 4, 'class': 'PER'},
            'junk',
          ],
        },
      );
      expect(back.spans.map((s) => s.start), [0, 10]);
      expect(back.isLabeled, isTrue);
      expect(TextSpanLabelModel(dataId: 'd0', labeledAt: _t, label: const []).isLabeled, isFalse);
    });

    test('putSpan: 정렬, 겹치면 새 구간이 이김 / trimRange: 공백 걷기', () {
      var spans = <EntitySpan>[];
      spans = putSpan(spans, const EntitySpan(start: 10, end: 13, classLabel: 'PER'));
      spans = putSpan(spans, const EntitySpan(start: 0, end: 5, classLabel: 'PER'));
      expect(spans.map((s) => s.start), [0, 10]);
      spans = putSpan(spans, const EntitySpan(start: 3, end: 11, classLabel: 'ORG'));
      expect(spans, [const EntitySpan(start: 3, end: 11, classLabel: 'ORG')]);

      expect(trimRange('  ab \n', 0, 6), (2, 4));
      expect(trimRange('ab', 2, 0), (0, 2));
      expect(trimRange('   ', 0, 3), isNull);
    });
  });

  group('텍스트 파일', () {
    test('decodeText: BOM 제거, 줄바꿈 \\n 통일, UTF-8', () {
      final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('가\r\nb\rc')]);
      expect(decodeText(bytes), '가\nb\nc');
    });

    test('txt·md는 텍스트, 데이터 JSON 저장·복원', () {
      expect(inferFileType(DataInfo(id: 'x', fileName: 'notes.TXT')), FileType.text);
      expect(inferFileType(DataInfo(id: 'x', fileName: 'readme.md')), FileType.text);
      expect(inferFileType(DataInfo(id: 'x', fileName: 'a.png')), FileType.image);
      final ud = UnifiedData.fromText(
        info: DataInfo(id: 'x', fileName: 'a.txt'),
        text: 'hi',
      );
      expect(ud.fileType, FileType.text);
      expect(ud.textData, 'hi');
      final back = UnifiedData.fromJson(ud.toJson());
      expect(back.textData, 'hi');
      expect(back, ud);
    });
  });

  group('VM', () {
    late InMemoryStorageHelper storage;
    late TextSpanLabelingViewModel vm;

    setUp(() async {
      storage = InMemoryStorageHelper();
      final p = _project();
      vm = TextSpanLabelingViewModel(
        project: p,
        storageHelper: storage,
        labelUseCases: LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage)),
        dataManager: LabelingDataManager(
          project: p,
          storageHelper: storage,
          initialDataList: [
            UnifiedData.fromText(info: p.dataInfos[0], text: _doc0),
            UnifiedData.fromText(info: p.dataInfos[1], text: _doc1),
          ],
        ),
      );
      addTearDown(vm.dispose);
      await vm.initialize();
    });

    test('선택 → 태그(공백은 걷음), 겹치면 교체, 저장된 라벨', () async {
      expect(vm.hasText, isTrue);
      expect(vm.text, _doc0);
      vm.setSelection(0, 6); // "Alice "
      expect(await vm.tagSelection('PER'), isTrue);
      expect(vm.spans, [const EntitySpan(start: 0, end: 5, classLabel: 'PER')]);
      expect(vm.spans.single.text, 'Alice');

      vm.setSelection(17, 22); // Seoul
      expect(await vm.tagSelection('LOC'), isTrue);
      expect(vm.spans.map((s) => s.classLabel), ['PER', 'LOC']);
      expect(vm.spanAt(18), 1);

      // 방금 붙인 구간이 선택됨 → 클래스를 누르면 그 구간을 다시 칠함
      expect(vm.selectedSpan, 1);
      vm.selectSpan(null);
      // 고른 범위도 구간도 없으면 아무것도 안 함
      expect(await vm.tagSelection('PER'), isFalse);

      // 겹치는 새 구간이 이김
      vm.setSelection(2, 10);
      await vm.tagSelection('ORG');
      expect(vm.spans.map((s) => s.classLabel), ['ORG', 'LOC']);

      final saved = vm.currentLabel as TextSpanLabelModel;
      expect(saved.spans, hasLength(2));
    });

    test('선택한 구간 다시 칠하기·지우기·실행 취소/다시 실행', () async {
      vm.setSelection(0, 5);
      await vm.tagSelection('PER');
      vm.selectSpan(0);
      expect(vm.selectedSpan, 0);
      await vm.tagSelection('ORG'); // 선택한 구간의 클래스 변경
      expect(vm.spans.single.classLabel, 'ORG');

      await vm.undo();
      expect(vm.spans.single.classLabel, 'PER');
      await vm.redo();
      expect(vm.spans.single.classLabel, 'ORG');

      vm.selectSpan(0);
      expect(await vm.deleteSelectedSpan(), isTrue);
      expect(vm.spans, isEmpty);
      await vm.undo();
      expect(vm.spans, hasLength(1));
      await vm.clearSpans();
      expect(vm.spans, isEmpty);
    });
  });

  group('코덱', () {
    final codec = LabelCodec(_project());

    test('글자 + occurrence로 위치 찾기, 위치·글자가 어긋나면 글자를 믿음', () {
      final m = codec.build('d0', {
        'spans': [
          {'class': 'PER', 'text': 'Bob', 'occurrence': 2},
          {'class': 'ORG', 'text': 'Acme'},
          {'class': 'PER', 'start': 0, 'end': 5},
          {'class': 'LOC', 'start': 0, 'end': 3, 'text': 'Seoul'},
        ],
      }, text: _doc0) as TextSpanLabelModel;
      expect(m.spans.map((s) => (s.start, s.end, s.classLabel, s.text)), [
        (0, 5, 'PER', 'Alice'),
        (17, 22, 'LOC', 'Seoul'),
        (24, 27, 'PER', 'Bob'),
        (37, 41, 'ORG', 'Acme'),
      ]);
    });

    test('오류: 없는 글자, 없는 occurrence, 범위 밖, 모르는 클래스, 본문 없이 글자만', () {
      Matcher fails(String part) => throwsA(isA<AgentToolError>().having((e) => e.message, 'message', contains(part)));
      Map<String, dynamic> one(Map<String, dynamic> s) => {
        'spans': [s],
      };
      expect(() => codec.build('d0', one({'class': 'PER', 'text': 'Carol'}), text: _doc0), fails('does not appear'));
      expect(() => codec.build('d0', one({'class': 'PER', 'text': 'Bob', 'occurrence': 3}), text: _doc0), fails('2 time(s)'));
      expect(() => codec.build('d0', one({'class': 'PER', 'start': 40, 'end': 99}), text: _doc0), fails('past the end'));
      expect(() => codec.build('d0', one({'class': 'DATE', 'text': 'Bob'}), text: _doc0), throwsA(isA<AgentToolError>()));
      expect(() => codec.build('d0', one({'class': 'PER', 'text': 'Bob'})), fails('start'));
      expect(() => codec.build('d0', {'spans': 'Bob'}, text: _doc0), fails('"spans" must be a list'));
    });

    test('자동 라벨: 본문에 없는 글자는 버리고 occurrence는 범위 안으로', () {
      final out = ClaudeLabeler.toCodecJson(
        _project(),
        {
          'spans': [
            {'class': 'PER', 'text': 'Bob', 'occurrence': 2},
            {'class': 'PER', 'text': 'Bob', 'occurrence': 7},
            {'class': 'ORG', 'text': 'Initech'},
            {'class': 'ORG', 'text': ''},
          ],
        },
        [const AutoLabelFile.text(name: 'a.txt', text: _doc0)],
      );
      expect(out['spans'], [
        {'class': 'PER', 'text': 'Bob', 'occurrence': 2},
        {'class': 'PER', 'text': 'Bob', 'occurrence': 1},
      ]);
    });
  });

  group('내보내기', () {
    Future<Map<String, String>> files(LabelExporter e, ExportFormat f) async {
      final a = await e.build(ExportOptions(formats: {f}));
      if (!a.fileName.endsWith('.zip')) return {a.fileName: utf8.decode(a.bytes)};
      return {for (final x in ZipDecoder().decodeBytes(a.bytes).files) x.name: utf8.decode(x.content)};
    }

    LabelExporter exporter() => LabelExporter(
      project: _project(),
      labels: {
        'd0': TextSpanLabelModel(
          dataId: 'd0',
          labeledAt: _t,
          label: const [
            EntitySpan(start: 0, end: 5, classLabel: 'PER', text: 'Alice'),
            EntitySpan(start: 17, end: 22, classLabel: 'LOC', text: 'Seoul'),
          ],
        ),
      },
      readData: (d) async => base64Decode(d.base64Content!),
    );

    test('형식 목록: JSONL 기본, COCO 없음', () {
      expect(defaultExportFormat(LabelingMode.textSpan), ExportFormat.jsonl);
      expect(exportFormatsFor(LabelingMode.textSpan), containsAll([ExportFormat.jsonl, ExportFormat.csv]));
      expect(exportFormatsFor(LabelingMode.textSpan), isNot(contains(ExportFormat.coco)));
    });

    test('JSONL: 본문 + doccano label + spans', () async {
      final out = await files(exporter(), ExportFormat.jsonl);
      final jsonl = out.entries.firstWhere((e) => e.key.endsWith('labels.jsonl')).value;
      final rows = [for (final l in const LineSplitter().convert(jsonl)) jsonDecode(l) as Map<String, dynamic>];
      final r0 = rows.firstWhere((r) => r['file_name'] == 'a.txt');
      expect(r0['text'], _doc0);
      expect(r0['label'], [
        [0, 5, 'PER'],
        [17, 22, 'LOC'],
      ]);
      expect((r0['spans'] as List).first, {'start': 0, 'end': 5, 'class': 'PER', 'text': 'Alice'});
    });

    test('CSV: 구간마다 한 줄', () async {
      final out = await files(exporter(), ExportFormat.csv);
      final csv = out.entries.firstWhere((e) => e.key.endsWith('labels.csv')).value;
      final lines = const LineSplitter().convert(csv);
      expect(lines.first, 'file_name,start,end,class,text');
      expect(lines, containsAll(['a.txt,0,5,PER,Alice', 'a.txt,17,22,LOC,Seoul']));
    });
  });

  group('예측 가져오기', () {
    test('spaCy [start, end, label]와 HF {entity_group, start, end, word}', () {
      final plan = parsePredictions(
        _project(),
        'preds.json',
        jsonEncode([
          {
            'file': 'a.txt',
            'ents': [
              [0, 5, 'PER'],
            ],
          },
          {
            'file': 'b.md',
            'entities': [
              {'entity_group': 'LOC', 'start': 0, 'end': 2, 'word': '둘째'},
            ],
          },
        ]),
      );
      expect(plan.invalid, isEmpty);
      expect((plan.labels['d0'] as TextSpanLabelModel).spans.single, const EntitySpan(start: 0, end: 5, classLabel: 'PER'));
      final s1 = (plan.labels['d1'] as TextSpanLabelModel).spans.single;
      expect((s1.classLabel, s1.text), ('LOC', '둘째'));
    });
  });
}
