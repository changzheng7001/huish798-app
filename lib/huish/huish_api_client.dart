// huish/huish_api_client.dart —— 惠生活798 API 客户端。
//
// 改自参考项目 huish-main/lib/api/api_client.dart（接口签名保持一致，
// 方便以后上游更新时 diff 对比）。改动点：
//   - Token 存储从 SharedPreferences 改为 flutter_secure_storage（项目硬约束）
//   - SSL Pinning 占位未启用（参考项目也未配置）

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../core/debug_log.dart';
import '../core/logging_http_client.dart';

class HuishApiClient {
  static const String _baseUrl = 'https://i.ilife798.com';

  // Secure Storage keys（前缀 huish_ 与教务账号隔离）
  static const _kToken = 'huish_auth_token';
  static const _kUid = 'huish_auth_uid';
  static const _kEid = 'huish_auth_eid';
  static const _kPhone = 'huish_auth_phone';

  // SHA256 fingerprints of trusted certificates (uppercase hex, colon-separated)
  // Get them: openssl s_client -connect i.ilife798.com:443 -servername i.ilife798.com </dev/null 2>/dev/null | openssl x509 -noout -fingerprint -sha256
  static const _pinnedCerts = <String>{
    // Replace with real fingerprint from the server
    'PLACEHOLDER',
  };

  late final http.Client _client;
  final _storage = const FlutterSecureStorage();

  String? _token;
  String? _uid;
  String? _eid;

  // 登录链路的 cookie 会话（验证码 → 短信 → 登录）。
  final Map<String, String> _cookies = {};

  HuishApiClient() {
    _client = LoggingHttpClient(_createPinnedClient());
  }

  static String _certSha256(X509Certificate cert) {
    final hash = crypto.sha256.convert(cert.der);
    return hash.toString();
  }

  http.Client _createPinnedClient() {
    final httpClient = HttpClient();
    httpClient.connectionTimeout = const Duration(seconds: 15);
    httpClient.badCertificateCallback =
        (X509Certificate cert, String host, int port) {
          if (host != 'i.ilife798.com') return false;
          if (_pinnedCerts.contains('PLACEHOLDER'))
            return true; // SSL Pinning 未启用（参考项目占位）
          return _pinnedCerts.contains(_certSha256(cert));
        };
    return IOClient(httpClient);
  }

  // 版本头是「协议标识」，与官方 App 的 versionName（3.1.10）无关：
  // 设备控制通道固定 ApplicationType=1,1 + VersionCode=3.1.9。
  // UA + VersionCode 必须配套：Android_ilife798_<同一个值>。
  // 对齐上游 Ncepu-Assistant（docs/huish-login-sign.md）。
  static const String _versionName = '3.1.9';
  static const String _versionCode = '3.1.9';

  // /acc/login 的客户端签名盐值（对齐上游文档）。
  // 官方会随客户端更新更换，失效时表现为「验签失败」；此时改走 Token 登录。
  static const String _signSalt = 'AbCdEfGhIjKlMnOpQrStUvWxYz12345';

  Map<String, String> get _baseHeaders => {
    'ApplicationType': '1,1',
    'VersionCode': _versionCode,
    'user-agent': 'Android_ilife798_$_versionName',
    'Accept-Language': 'zh-Hans-CN;q=1',
  };

  Map<String, String> get _authHeaders {
    final h = <String, String>{..._baseHeaders};
    final t = _token;
    if (t != null) h['Authorization'] = t;
    // 验证码 → 短信 → 登录 是一条 cookie 会话，缺了 login 会被判失败。
    if (_cookies.isNotEmpty) {
      h['cookie'] = _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');
    }
    return h;
  }

  /// 从响应头 set-cookie 提取 cookie（名=值），供登录链路串会话。
  void _saveCookies(http.Response resp) {
    final raw = resp.headers['set-cookie'];
    if (raw == null || raw.isEmpty) return;
    for (final part in raw.split(',')) {
      final seg = part.trim();
      final idx = seg.indexOf(';');
      final nv = (idx >= 0 ? seg.substring(0, idx) : seg).trim();
      final eq = nv.indexOf('=');
      if (eq > 0) {
        _cookies[nv.substring(0, eq).trim()] = nv.substring(eq + 1).trim();
      }
    }
  }

  Future<void> _persistToken([String? phone]) async {
    if (_token != null) {
      await _storage.write(key: _kToken, value: _token!);
      await _storage.write(key: _kUid, value: _uid ?? '');
      await _storage.write(key: _kEid, value: _eid ?? '');
      if (phone != null) {
        await _storage.write(key: _kPhone, value: phone);
      }
    }
  }

  Future<bool> restoreToken() async {
    final t = await _storage.read(key: _kToken);
    if (t != null && t.isNotEmpty) {
      _token = t;
      _uid = await _storage.read(key: _kUid);
      _eid = await _storage.read(key: _kEid);
      return true;
    }
    return false;
  }

  Future<String?> readSavedPhone() async {
    return await _storage.read(key: _kPhone);
  }

  Future<void> clearToken() async {
    _token = null;
    _uid = null;
    _eid = null;
    await _storage.delete(key: _kToken);
    await _storage.delete(key: _kUid);
    await _storage.delete(key: _kEid);
    await _storage.delete(key: _kPhone);
  }

  bool get isLoggedIn => _token != null;
  String? get token => _token;
  String? get uid => _uid;
  String? get eid => _eid;

  // ── 登录 ────────────────────────────────────────────────

  double _randS() {
    final rng = Random();
    return rng.nextDouble();
  }

  Future<HuishCaptchaResult> getCaptcha() async {
    final s = _randS();
    final r = DateTime.now().millisecondsSinceEpoch;
    final url = Uri.parse('$_baseUrl/api/v1/captcha/?s=$s&r=$r');
    final resp = await _client.get(url, headers: _baseHeaders);
    // 验证码可能下发 cookie，参与 captcha → sms → login 的会话关联。
    _saveCookies(resp);
    return HuishCaptchaResult(
      s: s,
      r: r,
      imageBytes: resp.bodyBytes,
      contentType: resp.headers['content-type'] ?? 'image/png',
    );
  }

  Future<HuishApiResponse> sendSmsCode({
    required String phone,
    required String captchaCode,
    required double captchaS,
  }) async {
    final resp = await _post(
      '/api/v1/acc/login/code',
      data: {'authCode': captchaCode, 's': captchaS, 'un': phone},
    );
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  /// 登录签名：md5("authCode=" + 短信码 + "&un=" + 手机号 + 盐)，放在 URL 查询串上。
  String _loginSign(String phone, String smsCode) {
    final raw = 'authCode=$smsCode&un=$phone$_signSalt';
    return crypto.md5.convert(utf8.encode(raw)).toString();
  }

  Future<HuishApiResponse> login({
    required String phone,
    required String smsCode,
  }) async {
    final resp = await _post(
      '/api/v1/acc/login',
      data: {'un': phone, 'authCode': smsCode},
      query: {'sign': _loginSign(phone, smsCode)},
    );
    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final result = HuishApiResponse.fromJson(json);
    if (result.code == 0 && json['data'] != null) {
      final al = json['data']['al'];
      if (al != null) {
        _token = al['token'] as String?;
        _uid = al['uid'] as String?;
        _eid = al['eid'] as String?;
        await _persistToken(phone);
      }
    }
    return result;
  }

  /// 用官方 App 已有的 token 登录。
  /// 2026-11 起 /acc/login 强制校验官方客户端签名，第三方无法通过；
  /// 但其余接口（view-info / dev/start / bill…）只校验 Authorization，
  /// 所以可以直接复用官方 App 里已经登录的 token。
  Future<HuishApiResponse> loginWithToken(
    String rawToken, {
    String? phone,
  }) async {
    final t = rawToken.trim();
    if (t.isEmpty) {
      return HuishApiResponse(code: -1, msg: 'Token 为空');
    }
    _token = t;
    _uid = null;
    _eid = null;
    final resp = await _get('/api/v1/acc/view-info');
    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final result = HuishApiResponse.fromJson(json);
    if (result.isSuccess) {
      final d = result.dataMap;
      if (d != null) {
        final id = d['id'] ?? d['uid'] ?? d['accountId'];
        _uid = id?.toString();
        _eid = _findString(d, 'eid');
      }
      await _persistToken(phone);
    } else {
      // 校验失败就不要留下脏 token，避免下次启动误判已登录
      _token = null;
      _uid = null;
      _eid = null;
      await clearToken();
    }
    return result;
  }

  /// 在嵌套 data 里找第一个非空的字符串字段（eid 有时在 wallet 之类子对象里）。
  String? _findString(Map<String, dynamic> map, String key, [int depth = 0]) {
    final v = map[key];
    if (v is String && v.isNotEmpty) return v;
    if (v is num) return v.toString();
    if (depth >= 2) return null;
    for (final val in map.values) {
      if (val is Map<String, dynamic>) {
        final r = _findString(val, key, depth + 1);
        if (r != null) return r;
      }
    }
    return null;
  }

  // ── 设备 ────────────────────────────────────────────────

  Future<HuishApiResponse> getMaster() async {
    final resp = await _get('/api/v1/ui/app/master');
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  Future<HuishApiResponse> getDeviceHome(
    String deviceId, {
    int apply = 6,
  }) async {
    final resp = await _get(
      '/api/v1/ui/app/dev/home/1?did=$deviceId&apply=$apply',
    );
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  Future<HuishApiResponse> getDeviceStatus(String deviceId) async {
    final resp = await _get(
      '/api/v1/ui/app/dev/status?did=$deviceId&more=false',
    );
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  /// 启动设备（出水授权）。ptype=91 对齐 NcepuJw（华电同学真机可用）。
  Future<HuishApiResponse> startDevice(
    String deviceId, {
    int ptype = 91,
  }) async {
    final resp = await _get(
      '/api/v1/dev/start?did=$deviceId&upgrade=true&ptype=$ptype&rcp=false',
    );
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  Future<HuishApiResponse> stopDevice(String deviceId) async {
    final resp = await _get('/api/v1/dev/end?did=$deviceId');
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  Future<HuishApiResponse> favoriteDevice(
    String deviceId, {
    bool remove = false,
  }) async {
    final resp = await _get(
      '/api/v1/dev/favo?did=$deviceId&remove=${remove ? 1 : 0}',
    );
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  /// Get QR / device usage info（扫码绑定设备用）.
  Future<HuishApiResponse> getDeviceQr(String deviceId) async {
    final resp = await _get('/api/v1/qr/use?id=$deviceId');
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  // ── 账单 / 钱包 ──────────────────────────────────────────

  Future<HuishApiResponse> getWalletOwner(String eid) async {
    final resp = await _get('/api/v1/acc/wallet/owner?eid=$eid&all=true');
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  Future<HuishApiResponse> getBillList({
    int page = 0,
    int size = 20,
    int? status,
  }) async {
    final statusStr = status != null ? '&status=$status' : '';
    final resp = await _get(
      '/api/v1/bill/lst-owner?page=$page&size=$size&hasCount=true$statusStr',
    );
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  /// Get bill full detail.
  Future<HuishApiResponse> getBillDetail(String billId) async {
    final resp = await _get('/api/v1/bill/view-full?id=$billId');
    return HuishApiResponse.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  // ── 底层 HTTP ────────────────────────────────────────────
  // LoggingHttpClient 已在构造时包装 _client，自动记录 HTTP 层（method/url/status）。
  // 这里再解析响应体，记录业务层（code/msg），便于定位接口失败根因。

  /// 从响应体里提取 code/msg，记一条业务日志（开关关闭时零开销）。
  void _logBizResponse(String path, http.Response resp) {
    final dbg = AppDebugLog.instance;
    if (!dbg.isEnabled) return;
    try {
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final code = json['code'] ?? '?';
      final msg = json['msg'] ?? '';
      // 路径截取最后一段作为接口名，日志更紧凑
      final apiName = path.split('?').first.split('/').last;
      dbg.log('HUISH-BIZ', '$apiName → code=$code msg="$msg"');
    } catch (_) {
      dbg.log(
        'HUISH-BIZ',
        '解析响应失败: ${resp.body.substring(0, resp.body.length > 200 ? 200 : resp.body.length)}',
      );
    }
  }

  Future<http.Response> _get(String path) async {
    final url = Uri.parse('$_baseUrl$path');
    final resp = await _client.get(url, headers: _authHeaders);
    _saveCookies(resp);
    _logBizResponse(path, resp);
    return resp;
  }

  Future<http.Response> _post(
    String path, {
    required Map<String, dynamic> data,
    Map<String, String>? query,
  }) async {
    var urlStr = '$_baseUrl$path';
    if (query != null && query.isNotEmpty) {
      final qs = query.entries
          .map(
            (e) =>
                '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
          )
          .join('&');
      urlStr = '$urlStr?$qs';
    }
    final url = Uri.parse(urlStr);
    final resp = await _client.post(
      url,
      headers: {
        ..._authHeaders,
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(data),
    );
    _saveCookies(resp);
    _logBizResponse(path, resp);
    return resp;
  }

  void dispose() => _client.close();
}

class HuishCaptchaResult {
  final double s;
  final int r;
  final List<int> imageBytes;
  final String contentType;
  HuishCaptchaResult({
    required this.s,
    required this.r,
    required this.imageBytes,
    required this.contentType,
  });
}

class HuishApiResponse {
  final int code;
  final dynamic data;
  final int? time;
  final String msg; // 服务端返回的错误消息（如"设备未绑定"等）
  HuishApiResponse({required this.code, this.data, this.time, this.msg = ''});
  factory HuishApiResponse.fromJson(Map<String, dynamic> json) {
    return HuishApiResponse(
      code: json['code'] as int? ?? -1,
      data: json['data'],
      time: json['time'] as int?,
      msg: (json['msg'] as String?) ?? '',
    );
  }
  bool get isSuccess => code == 0;
  Map<String, dynamic>? get dataMap =>
      data is Map<String, dynamic> ? data : null;
  List<dynamic>? get dataList => data is List<dynamic> ? data : null;
}
