// test/features/cloud/collab/can_approve_test.dart
//
// 검수 확인 권한: 혼자 쓰는 프로젝트는 언제나, 공동 작업은 소유자·검수자만(편집자가 자기 라벨을 스스로 확인하지 않게).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:zae_labeler/src/features/cloud/domain/shared_project.dart';

void main() {
  ProviderContainer make(String? uid, {SharedProjectMeta? meta}) {
    final c = ProviderContainer(overrides: [currentUidProvider.overrideWithValue(uid), sharedMetaProvider.overrideWith((ref, id) => id == 'p' ? meta : null)]);
    addTearDown(c.dispose);
    return c;
  }

  const meta = SharedProjectMeta(id: 'p', owner: 'o', roles: {'o': SharedRole.owner, 'r': SharedRole.reviewer, 'e': SharedRole.editor, 'v': SharedRole.viewer});

  test('혼자 쓰는 프로젝트는 로그인과 상관없이 확인할 수 있음', () {
    expect(make(null).read(canApproveProvider('p')), isTrue);
  });

  test('공동 작업: 소유자·검수자만', () {
    expect(make('o', meta: meta).read(canApproveProvider('p')), isTrue);
    expect(make('r', meta: meta).read(canApproveProvider('p')), isTrue);
    expect(make('e', meta: meta).read(canApproveProvider('p')), isFalse);
    expect(make('v', meta: meta).read(canApproveProvider('p')), isFalse);
    expect(make('stranger', meta: meta).read(canApproveProvider('p')), isFalse);
  });
}
