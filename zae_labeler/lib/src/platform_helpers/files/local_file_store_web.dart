// lib/src/platform_helpers/files/local_file_store_web.dart
import 'package:idb_shim/idb_browser.dart';

import 'local_file_store.dart';

/// 웹: 브라우저 IndexedDB. (IndexedDB를 쓸 수 없는 환경에서는 idb_shim이 메모리로 대체합니다)
LocalFileStore createDefaultLocalFileStore() => IdbLocalFileStore(idbFactoryBrowser);
