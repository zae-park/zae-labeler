// lib/src/features/cloud/domain/shared_project.dart
//
// 공동 작업 프로젝트의 멤버·권한 정보(앱 안 표현). 저장 구조는 firestore.rules 설명 참고.
import 'package:flutter/foundation.dart';

enum SharedRole {
  owner,

  /// 검수자: 편집자처럼 라벨링하고, 의견 불일치를 확정합니다.
  reviewer,
  editor,
  viewer;

  static SharedRole? parse(Object? v) => SharedRole.values.where((r) => r.name == v).firstOrNull;

  bool get canEdit => this != SharedRole.viewer;

  /// 의견 불일치를 확정할 수 있는지(소유자·검수자)
  bool get canResolve => this == SharedRole.owner || this == SharedRole.reviewer;
}

@immutable
class SharedMember {
  final String uid;
  final String name;
  final SharedRole role;

  /// 이 사람이 마지막으로 고친 라벨 수(동기화할 때 셉니다)
  final int labels;

  const SharedMember({required this.uid, required this.name, required this.role, this.labels = 0});
}

@immutable
class SharedProjectMeta {
  final String id;
  final String owner;
  final Map<String, SharedRole> roles;
  final Map<String, String> names;

  /// uid → 마지막으로 고친 라벨 수
  final Map<String, int> labelCounts;

  /// 공동 작업 저장소(소유자 Google Drive)에 올린 데이터 파일(dataId → 바이트 수)
  final Map<String, int> dataFiles;

  /// 데이터 파일을 둔 소유자 Google Drive 폴더 id
  final String? driveFolder;

  /// 폴더를 "링크가 있는 사람 보기"로 열었는지(멤버가 로그인 없이 받음)
  final bool drivePublic;

  /// 폴더를 공유한 이메일(소유자가 기록)
  final Set<String> driveShared;

  /// uid → 이메일(멤버가 자기 것만 적음. Drive 폴더 공유에 씀)
  final Map<String, String> emails;

  const SharedProjectMeta({
    required this.id,
    required this.owner,
    required this.roles,
    this.names = const {},
    this.labelCounts = const {},
    this.dataFiles = const {},
    this.driveFolder,
    this.drivePublic = false,
    this.driveShared = const {},
    this.emails = const {},
  });

  /// 아직 Drive 폴더를 공유하지 않은 멤버 이메일(소유자 제외)
  List<String> get unsharedEmails => [
    for (final e in emails.entries)
      if (e.key != owner && roles.containsKey(e.key) && e.value.isNotEmpty && !driveShared.contains(e.value.toLowerCase())) e.value,
  ];

  /// 올린 데이터 파일의 전체 크기(바이트)
  int get dataBytes => dataFiles.values.fold(0, (a, b) => a + b);

  SharedRole? roleOf(String? uid) => uid == null ? null : roles[uid];

  int get memberCount => roles.length;

  /// 소유자 → 검수자 → 편집자 → 보기 순, 같은 권한은 이름순.
  List<SharedMember> get members {
    final list = [for (final e in roles.entries) SharedMember(uid: e.key, name: names[e.key] ?? '', role: e.value, labels: labelCounts[e.key] ?? 0)];
    list.sort((a, b) => a.role.index != b.role.index ? a.role.index.compareTo(b.role.index) : a.name.compareTo(b.name));
    return list;
  }

  List<String> get memberNames => [
    for (final m in members)
      if (m.name.trim().isNotEmpty) m.name,
  ];

  SharedProjectMeta copyWith({
    Map<String, SharedRole>? roles,
    Map<String, String>? names,
    Map<String, int>? labelCounts,
    Map<String, int>? dataFiles,
    String? driveFolder,
    bool? drivePublic,
    Set<String>? driveShared,
    Map<String, String>? emails,
  }) => SharedProjectMeta(
    id: id,
    owner: owner,
    roles: roles ?? this.roles,
    names: names ?? this.names,
    labelCounts: labelCounts ?? this.labelCounts,
    dataFiles: dataFiles ?? this.dataFiles,
    driveFolder: driveFolder ?? this.driveFolder,
    drivePublic: drivePublic ?? this.drivePublic,
    driveShared: driveShared ?? this.driveShared,
    emails: emails ?? this.emails,
  );

  static Map<String, int> _ints(Object? raw) => raw is Map
      ? {
          for (final e in raw.entries)
            if (e.value is num) '${e.key}': (e.value as num).toInt(),
        }
      : const {};

  /// Firestore 문서(또는 저장한 JSON)에서 읽습니다. 형식이 맞지 않으면 null.
  static SharedProjectMeta? fromDoc(String id, Map<String, dynamic> d) {
    final owner = d['owner'];
    final rawRoles = d['roles'];
    if (owner is! String || rawRoles is! Map) return null;
    final roles = <String, SharedRole>{
      for (final e in rawRoles.entries)
        if (SharedRole.parse(e.value) case final r?) '${e.key}': r,
    };
    final rawNames = d['names'];
    final rawEmails = d['emails'];
    final rawShared = d['drive_shared'];
    return SharedProjectMeta(
      id: id,
      owner: owner,
      roles: roles,
      names: rawNames is Map ? {for (final e in rawNames.entries) '${e.key}': '${e.value ?? ''}'} : const {},
      labelCounts: _ints(d['label_counts']),
      dataFiles: _ints(d['data_files']),
      driveFolder: d['drive_folder'] is String && (d['drive_folder'] as String).isNotEmpty ? d['drive_folder'] as String : null,
      drivePublic: d['drive_public'] == true,
      driveShared: rawShared is List ? {for (final e in rawShared) '$e'.toLowerCase()} : const {},
      emails: rawEmails is Map ? {for (final e in rawEmails.entries) '${e.key}': '${e.value ?? ''}'} : const {},
    );
  }

  Map<String, dynamic> toJson() => {
    'owner': owner,
    'roles': {for (final e in roles.entries) e.key: e.value.name},
    'names': names,
    'label_counts': labelCounts,
    'data_files': dataFiles,
    'drive_folder': ?driveFolder,
    'drive_public': drivePublic,
    'drive_shared': driveShared.toList(),
    'emails': emails,
  };
}

/// 초대 코드로 읽은 초대 정보.
@immutable
class InviteInfo {
  final String code;
  final String projectId;
  final String projectName;
  final SharedRole role;
  final String createdByName;
  final DateTime expiresAt;

  const InviteInfo({
    required this.code,
    required this.projectId,
    required this.projectName,
    required this.role,
    required this.createdByName,
    required this.expiresAt,
  });

  bool expired([DateTime? now]) => !expiresAt.isAfter(now ?? DateTime.now());
}

/// 붙여넣은 초대 링크·코드에서 코드만 꺼냅니다(`...?join=CODE`, `.../join/CODE`, 또는 코드 그대로).
String? parseInviteCode(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  String? code;
  if (uri != null && uri.hasScheme) {
    code = uri.queryParameters['join'];
    if (code == null && uri.fragment.isNotEmpty) code = Uri.tryParse(uri.fragment)?.queryParameters['join'];
    if (code == null) {
      final segs = uri.pathSegments;
      final i = segs.indexOf('join');
      if (i >= 0 && i + 1 < segs.length) code = segs[i + 1];
    }
  } else {
    code = text;
  }
  if (code == null || !RegExp(r'^[A-Za-z0-9]{16,64}$').hasMatch(code)) return null;
  return code;
}
