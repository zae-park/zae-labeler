// lib/src/core/env.dart

const String appFlavor = String.fromEnvironment('FLAVOR');

bool get isDev => appFlavor == 'development';
bool get isProd => appFlavor == 'production';

/// 빌드한 커밋 (CI에서 --dart-define=GIT_SHA=... 로 주입, 로컬 빌드는 빈 값)
const String gitSha = String.fromEnvironment('GIT_SHA');
