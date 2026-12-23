// lib/src/features/autolabel/providers/auto_label_provider.dart
//
// API 키·모델 설정(이 기기에만 저장, 클라우드 동기화 안 함)과 실행에 필요한 것들.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';

import '../../../core/models/data/data_info.dart';
import '../../../core/models/data/file_type.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../core/logic/cross_pairing.dart';
import '../../agent/providers/agent_bridge_provider.dart';
import '../../data/services/unified_data_decoder.dart' show decodeText;
import '../logic/claude_labeler.dart';

class AutoLabelSettings {
  final String apiKey;
  final String model;
  const AutoLabelSettings({this.apiKey = '', this.model = 'claude-opus-5-5'});
  bool get hasKey => apiKey.isNotEmpty;
}

class AutoLabelSettingsNotifier extends Notifier<AutoLabelSettings> {
  static const keyPref = 'autolabel_api_key';
  static const modelPref = 'autolabel_model';

  @override
  AutoLabelSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final model = prefs.getString(modelPref);
    return AutoLabelSettings(apiKey: prefs.getString(keyPref) ?? '', model: autoLabelModels.contains(model) ? model! : autoLabelModels.first);
  }

  Future<void> save({required String apiKey, required String model}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final key = apiKey.trim();
    if (key.isEmpty) {
      await prefs.remove(keyPref);
    } else {
      await prefs.setString(keyPref, key);
    }
    await prefs.setString(modelPref, model);
    state = AutoLabelSettings(apiKey: key, model: model);
  }

  /// 기본 모델만 바꿉니다(설정 화면·대화 상자에서 고르면 바로 저장).
  Future<void> setModel(String model) async {
    if (!autoLabelModels.contains(model)) return;
    await ref.read(sharedPreferencesProvider).setString(modelPref, model);
    state = AutoLabelSettings(apiKey: state.apiKey, model: model);
  }

  Future<void> forgetKey() => save(apiKey: '', model: state.model);
}

final autoLabelSettingsProvider = NotifierProvider<AutoLabelSettingsNotifier, AutoLabelSettings>(AutoLabelSettingsNotifier.new);

final autoLabelHttpClientProvider = Provider<http.Client>((ref) {
  final c = http.Client();
  ref.onDispose(c.close);
  return c;
});

/// 항목 id → Claude에게 보여 줄 파일들(이미지는 줄여서).
final autoLabelFileLoaderProvider = Provider<LoadFilesFor>((ref) {
  final storage = ref.read(storageHelperProvider);
  final transport = ref.read(agentBridgeTransportProvider);
  return (project, itemId) async {
    final infos = {for (final d in project.dataInfos) d.id: d};
    final List<DataInfo> files;
    if (project.mode == LabelingMode.crossClassification) {
      final pair = generateCrossPairs(infos.keys.toList()).where((c) => c.pairId == itemId).firstOrNull;
      files = pair == null ? const [] : [infos[pair.sourceId]!, infos[pair.targetId]!];
    } else {
      files = [?infos[itemId]];
    }
    if (files.isEmpty) throw StateError('No file for "$itemId".');
    return [for (final info in files) await _load(info, await storage.readDataBytes(info), transport.downscaleImage)];
  };
});

typedef LoadFilesFor = Future<List<AutoLabelFile>> Function(Project project, String itemId);

Future<AutoLabelFile> _load(DataInfo info, Uint8List bytes, Future<(Uint8List, String)> Function(Uint8List, String, {int maxSide}) downscale) async {
  if (FileTypeX.fromFilename(info.fileName) == FileType.image) {
    final mime = info.mimeType ?? (info.fileName.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg');
    // 긴 변 1568px 이하면 Claude가 다시 줄이지 않으므로 받은 픽셀 좌표가 이 이미지와 그대로 맞습니다.
    final (data, outMime) = await downscale(bytes, mime, maxSide: 1568);
    final (w, h) = await _sizeOf(data);
    return AutoLabelFile.image(name: info.fileName, bytes: data, mimeType: outMime, width: w, height: h);
  }
  const maxChars = 50000;
  final text = decodeText(bytes);
  return AutoLabelFile.text(name: info.fileName, text: text.length > maxChars ? '${text.substring(0, maxChars)}\n… (truncated)' : text);
}

Future<(int, int)> _sizeOf(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final size = (frame.image.width, frame.image.height);
  frame.image.dispose();
  codec.dispose();
  return size;
}
