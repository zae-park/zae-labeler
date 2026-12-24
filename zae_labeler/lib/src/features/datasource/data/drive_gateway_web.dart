// lib/src/features/datasource/data/drive_gateway_web.dart
//
// Google Identity Services(토큰) + Google Picker를 js_interop로 부릅니다.
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'drive_gateway.dart';

const _gisSrc = 'https://accounts.google.com/gsi/client';
const _gapiSrc = 'https://apis.google.com/js/api.js';

Future<void> _loadScript(String src) async {
  if (_loaded.contains(src)) return;
  final c = Completer<void>();
  final s = web.HTMLScriptElement()
    ..src = src
    ..async = true
    ..defer = true;
  s.onload = ((web.Event _) => c.complete()).toJS;
  s.onerror = ((web.Event _) => c.completeError(const DriveException(DriveProblem.scriptFailed))).toJS;
  web.document.head!.append(s);
  await c.future.timeout(const Duration(seconds: 20), onTimeout: () => throw const DriveException(DriveProblem.scriptFailed, 'timeout'));
  _loaded.add(src);
}

final _loaded = <String>{};

// Google Picker 창은 최소 566×350으로 그려져 휴대폰에서는 화면 밖으로 넘칩니다.
// 좁은 화면에서는 창을 화면 전체로 펼칩니다(한 번만 넣음).
const _narrowCss = '''
@media (max-width: 600px), (max-height: 480px) {
  .picker-dialog { left: 0 !important; top: 0 !important; width: 100vw !important; height: 100dvh !important; }
  .picker-dialog-content, .picker-dialog-content iframe { width: 100vw !important; height: 100dvh !important; }
}''';
var _styled = false;

void _fitPickerToScreen() {
  if (_styled) return;
  _styled = true;
  final style = web.HTMLStyleElement()..textContent = _narrowCss;
  web.document.head!.append(style);
}

int _size(JSAny? v) {
  if (v == null) return 0;
  if (v.typeofEquals('number')) return (v as JSNumber).toDartDouble.round();
  if (v.typeofEquals('string')) return int.tryParse((v as JSString).toDart) ?? 0;
  return 0;
}

JSObject _obj(JSObject o, String key) {
  final v = o[key];
  if (v == null || v.isUndefinedOrNull) throw DriveException(DriveProblem.scriptFailed, 'missing $key');
  return v as JSObject;
}

class _WebDriveGateway implements DriveGateway {
  JSObject? _tokenClient;
  Completer<String>? _pending;
  bool _pickerReady = false;

  @override
  bool get supported => true;

  @override
  Future<void> prepare({required String clientId}) async {
    if (_tokenClient != null && _pickerReady) return;
    await Future.wait([_loadScript(_gisSrc), _loadScript(_gapiSrc)]);

    if (!_pickerReady) {
      final gapi = _obj(globalContext, 'gapi');
      final c = Completer<void>();
      gapi.callMethod('load'.toJS, 'picker'.toJS, (() => c.complete()).toJS);
      await c.future.timeout(const Duration(seconds: 20), onTimeout: () => throw const DriveException(DriveProblem.scriptFailed, 'picker'));
      _pickerReady = true;
    }

    final oauth2 = _obj(_obj(_obj(globalContext, 'google'), 'accounts'), 'oauth2');
    final config = JSObject()
      ..['client_id'] = clientId.toJS
      ..['scope'] = driveFileScope.toJS
      ..['callback'] = ((JSObject resp) {
        final p = _pending;
        _pending = null;
        if (p == null || p.isCompleted) return;
        final error = (resp['error'] as JSString?)?.toDart;
        if (error != null) {
          p.completeError(DriveException(DriveProblem.consentDenied, error));
          return;
        }
        final granted = (oauth2.callMethod('hasGrantedAllScopes'.toJS, resp, driveFileScope.toJS) as JSBoolean?)?.toDart ?? false;
        final token = (resp['access_token'] as JSString?)?.toDart;
        if (!granted || token == null) {
          p.completeError(const DriveException(DriveProblem.consentDenied, 'scope'));
          return;
        }
        p.complete(token);
      }).toJS
      ..['error_callback'] = ((JSObject err) {
        final p = _pending;
        _pending = null;
        if (p == null || p.isCompleted) return;
        final type = (err['type'] as JSString?)?.toDart;
        p.completeError(
          DriveException(switch (type) {
            'popup_failed_to_open' => DriveProblem.popupBlocked,
            'popup_closed' => DriveProblem.popupClosed,
            _ => DriveProblem.consentDenied,
          }, type),
        );
      }).toJS;
    _tokenClient = oauth2.callMethod('initTokenClient'.toJS, config) as JSObject;
  }

  @override
  Future<String> requestToken({bool consent = false}) {
    final client = _tokenClient;
    if (client == null) return Future.error(const DriveException(DriveProblem.scriptFailed, 'not prepared'));
    _pending?.completeError(const DriveException(DriveProblem.popupClosed));
    final c = _pending = Completer<String>();
    // 클릭 처리 안에서 바로 불러야 팝업이 막히지 않습니다.
    client.callMethod('requestAccessToken'.toJS, JSObject()..['prompt'] = (consent ? 'consent' : '').toJS);
    return c.future;
  }

  @override
  Future<List<DriveFile>?> pick({
    required String token,
    required String apiKey,
    required String appId,
    required List<String> mimeTypes,
    String? locale,
    String? parentId,
  }) {
    final picker = _obj(_obj(globalContext, 'google'), 'picker');
    final viewId = _obj(picker, 'ViewId');
    final view = (picker['DocsView'] as JSFunction).callAsConstructor<JSObject>(viewId['DOCS']);
    if (mimeTypes.isNotEmpty) view.callMethod('setMimeTypes'.toJS, mimeTypes.join(',').toJS);
    if (parentId != null) view.callMethod('setParent'.toJS, parentId.toJS);
    view.callMethod('setIncludeFolders'.toJS, true.toJS);
    view.callMethod('setSelectFolderEnabled'.toJS, false.toJS);

    final response = _obj(picker, 'Response');
    final action = _obj(picker, 'Action');
    final document = _obj(picker, 'Document');
    String key(JSObject o, String k) => (o[k] as JSString).toDart;

    final c = Completer<List<DriveFile>?>();
    final builder = (picker['PickerBuilder'] as JSFunction).callAsConstructor<JSObject>();
    builder.callMethod('addView'.toJS, view);
    builder.callMethod('enableFeature'.toJS, _obj(picker, 'Feature')['MULTISELECT_ENABLED']);
    builder.callMethod('setOAuthToken'.toJS, token.toJS);
    builder.callMethod('setDeveloperKey'.toJS, apiKey.toJS);
    builder.callMethod('setAppId'.toJS, appId.toJS);
    builder.callMethod('setMaxItems'.toJS, 500.toJS);
    if (locale != null) builder.callMethod('setLocale'.toJS, locale.toJS);
    // 화면 크기에 맞춤(Picker가 최소·최대 크기 안으로 맞춰 줌)
    builder.callMethod('setSize'.toJS, (web.window.innerWidth - 16).toJS, (web.window.innerHeight - 16).toJS);
    _fitPickerToScreen();
    builder.callMethod(
      'setCallback'.toJS,
      ((JSObject data) {
        final act = (data[key(response, 'ACTION')] as JSString?)?.toDart;
        if (act == key(action, 'CANCEL')) {
          if (!c.isCompleted) c.complete(null);
        } else if (act == key(action, 'PICKED')) {
          final docs = (data[key(response, 'DOCUMENTS')] as JSArray<JSObject>?)?.toDart ?? const [];
          final files = [
            for (final d in docs)
              DriveFile(
                id: (d[key(document, 'ID')] as JSString).toDart,
                name: (d[key(document, 'NAME')] as JSString?)?.toDart ?? 'file',
                mimeType: (d[key(document, 'MIME_TYPE')] as JSString?)?.toDart ?? '',
                size: _size(d['sizeBytes']),
              ),
          ];
          if (!c.isCompleted) c.complete(files);
        }
      }).toJS,
    );
    final built = builder.callMethod('build'.toJS) as JSObject;
    built.callMethod('setVisible'.toJS, true.toJS);
    return c.future;
  }
}

DriveGateway createDriveGateway() => _WebDriveGateway();
