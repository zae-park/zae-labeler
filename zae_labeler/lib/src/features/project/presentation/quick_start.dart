// lib/src/features/project/presentation/quick_start.dart
//
// 폴더 하나로 바로 시작: 목록 화면에서 폴더(또는 파일)를 고르거나 끌어다 놓으면
// 새 프로젝트 화면을 열고 데이터를 넣은 채로 시작합니다. 이름은 폴더 이름, 클래스는 하위 폴더 이름에서 채웁니다.
//
// 고르는 창은 목록 화면에서 엽니다. 브라우저는 사용자가 누른 직후에만 폴더 선택창을 열 수 있어서,
// 화면을 넘긴 뒤에 열면 막힐 수 있습니다.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/data/data_info.dart';
import '../../../infra/drop/file_drop.dart' show DroppedItems;
import '../../../infra/folder/folder_access.dart' show LinkedFolder;
import '../../../infra/infra_providers.dart';

/// 새 프로젝트를 시작할 때 미리 넣을 데이터.
sealed class QuickStartSeed {
  const QuickStartSeed();
}

/// 연결한 폴더(복사하지 않음, 웹: 크롬·엣지)
class FolderSeed extends QuickStartSeed {
  final LinkedFolder folder;
  const FolderSeed(this.folder);
}

/// 고른 파일(웹은 이 브라우저에 보관, 데스크톱은 경로). ZIP은 풀어서 넣습니다.
class FilesSeed extends QuickStartSeed {
  final List<DataInfo> files;
  const FilesSeed(this.files);
}

/// 끌어다 놓은 파일·폴더
class DropSeed extends QuickStartSeed {
  final DroppedItems items;
  const DropSeed(this.items);
}

/// 이 환경에서 "폴더로 바로 시작"이 폴더를 고르는지(아니면 파일을 고름).
bool quickStartPicksFolder(WidgetRef ref) => kIsWeb ? ref.read(folderAccessProvider).supported : true;

/// 폴더(안 되면 파일)를 고릅니다. 취소하면 null.
Future<QuickStartSeed?> pickQuickStartSeed(WidgetRef ref) async {
  if (kIsWeb && ref.read(folderAccessProvider).supported) {
    final folder = await ref.read(folderAccessProvider).pickFolder();
    return folder == null ? null : FolderSeed(folder);
  }
  // 웹(폴더 연결이 안 되는 브라우저)은 여러 파일, 데스크톱은 폴더를 고릅니다.
  final files = await ref.read(dataInfoPickerProvider).pick();
  return files.isEmpty ? null : FilesSeed(files);
}
