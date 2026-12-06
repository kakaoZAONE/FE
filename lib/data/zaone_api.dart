import '../core/api/api_client.dart';
import '../core/api/api_config.dart';
import '../core/image_pick/picked_image.dart';
import '../pages/home/home_assets.dart';
import 'local_samples.dart';
import 'models.dart';

/// 자원도감 백엔드 API (`loopers-commerce` · /api/v1)
///
/// `API_BASE_URL`이 있으면 [RemoteZaoneApi], 없으면 [MockZaoneApi]를 쓴다.
abstract class ZaoneApi {
  static ZaoneApi instance = ApiConfig.useMock
      ? MockZaoneApi()
      : RemoteZaoneApi();

  // 샘플 (101 · 102)
  Future<List<SampleMaterial>> samples();
  Future<SampleMaterial> sample(String sampleId);

  // 소재 등록 (201 ~ 206)
  Future<void> ensureGuestSession();
  Future<MaterialCategories> categories();
  Future<String> uploadImage(PickedImage image);
  Future<int> registerMaterial(List<String> imageAssetIds, MaterialForm form);
  Future<MaterialDetail> material(int materialId);

  /// 207 소재 정보 수정 — 바꿀 칸만 보낸다. (v4 디자인에 수정 화면이 생기면 연결)
  Future<MaterialDetail> updateMaterial(
    int materialId,
    Map<String, dynamic> fields,
  );

  // 놀이 장면 (401 ~ 403 · 503)
  Future<Exploration> createExploration(
    int materialId, {
    String? additionalPrompt,
    String? requestKey,
  });
  Future<Exploration> exploration(int explorationId, {bool latest = false});

  /// 장면 하나 다시 만들기. 실패하면 [ApiException]을 던진다.
  Future<PlayScene> regenerateScene(
    int explorationId,
    SceneType type, {
    String? additionalPrompt,
  });
  Future<void> saveExploration(int explorationId);

  // 인증 (501 ~ 504)
  Future<AuthUser> signup({
    required String email,
    required String companyName,
    required String password,
    required String passwordConfirm,
  });
  Future<AuthUser> login({required String email, required String password});

  /// 로그인하지 않았으면 null
  Future<AuthUser?> me();
  Future<void> logout();

  // 내 탐색 기록 (601 ~ 605)
  Future<List<MaterialCardInfo>> myMaterials({String? query});
  Future<List<ExplorationItem>> materialExplorations(int materialId);
  Future<void> deleteExploration(int explorationId);

  /// 604 탐색 선택 삭제 — 삭제된 id 목록 (v4 디자인에 선택 삭제 화면이 생기면 연결)
  Future<List<int>> deleteExplorations(List<int> explorationIds);

  /// 605 소재 전체 삭제 — 함께 삭제된 탐색 수
  Future<int> deleteMaterial(int materialId);
}

// ---------------------------------------------------------------- 실제 연동

class RemoteZaoneApi implements ZaoneApi {
  RemoteZaoneApi({ApiClient client = const ApiClient()}) : _client = client;

  final ApiClient _client;

  Map<String, dynamic> _map(Object? v) =>
      v is Map<String, dynamic> ? v : <String, dynamic>{};

  List<Map<String, dynamic>> _list(Object? v) => [
    for (final e in (v is List ? v : const []))
      if (e is Map<String, dynamic>) e,
  ];

  String _key() =>
      '${DateTime.now().microsecondsSinceEpoch}-${identityHashCode(Object())}';

  @override
  Future<List<SampleMaterial>> samples() async {
    final result = _map(await _client.get('/api/v1/samples'));
    return [
      for (final s in _list(result['samples']))
        _sampleSummary(s),
    ];
  }

  SampleMaterial _sampleSummary(Map<String, dynamic> j) {
    final id = j['sampleId'] as String? ?? '';
    final local = LocalSamples.byId(id);
    return SampleMaterial(
      id: id,
      name: j['name'] as String? ?? local?.name ?? '',
      coverAsset: local?.coverAsset ?? HomeAssets.paperTube[0],
      coverUrl: j['thumbnailUrl'] as String?,
      form: local?.form ?? MaterialForm(name: j['name'] as String? ?? ''),
      scenes: local?.scenes ?? const [],
    );
  }

  @override
  Future<SampleMaterial> sample(String sampleId) async {
    final j = _map(
      await _client.get('/api/v1/samples/${Uri.encodeComponent(sampleId)}'),
    );
    final local = LocalSamples.byId(sampleId);
    final material = _map(j['material']);
    // 서버 샘플에는 분류 정보만 있어 나머지 칸은 앱 내장 예시로 채운다.
    final form = (local?.form.copy() ?? MaterialForm())
      ..name = material['name'] as String? ?? local?.name ?? '';
    final types = material['materialTypes'];
    if (types is List && types.isNotEmpty) {
      form.materialTypes
        ..clear()
        ..addAll(types.whereType<String>());
    }
    final shapes = material['shapes'];
    if (shapes is List && shapes.isNotEmpty) {
      form.shapes
        ..clear()
        ..addAll(shapes.whereType<String>());
    }
    final features = material['features'];
    if (features is List && features.isNotEmpty) {
      form.features
        ..clear()
        ..addAll(features.whereType<String>());
    }
    final scenes = [
      for (final s in _list(j['scenes']))
        PlayScene.fromJson(
          s,
          fallbackAsset: LocalSamples.sceneAsset(
            sampleId,
            SceneType.parse(s['sceneType'] as String?) ?? SceneType.explore,
          ),
        ),
    ];
    return SampleMaterial(
      id: sampleId,
      name: form.name,
      coverAsset: local?.coverAsset ?? HomeAssets.paperTube[0],
      form: form,
      scenes: scenes.isEmpty ? (local?.scenes ?? const []) : scenes,
    );
  }

  @override
  Future<void> ensureGuestSession() async {
    await _client.post('/api/v1/guest-sessions');
  }

  @override
  Future<MaterialCategories> categories() async {
    try {
      final j = _map(await _client.get('/api/v1/material-categories'));
      final c = MaterialCategories.fromJson(j);
      return c.materialTypes.isEmpty ? MaterialCategories.fallback : c;
    } on ApiException {
      return MaterialCategories.fallback;
    }
  }

  @override
  Future<String> uploadImage(PickedImage image) async {
    final contentType = image.mimeType.isNotEmpty
        ? image.mimeType
        : (image.name.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg');
    final prepared = _map(
      await _client.post(
        '/api/v1/uploads',
        json: {
          'fileName': image.name,
          'contentType': contentType,
          'sizeBytes': image.size,
        },
      ),
    );
    final assetId = prepared['assetId'] as String;
    await _client.putFile(
      prepared['uploadUrl'] as String,
      image.bytes,
      contentType,
    );
    await _client.post('/api/v1/uploads/$assetId/complete');
    return assetId;
  }

  @override
  Future<int> registerMaterial(
    List<String> imageAssetIds,
    MaterialForm form,
  ) async {
    final j = _map(
      await _client.post(
        '/api/v1/materials',
        json: {'imageAssetIds': imageAssetIds, ...form.toJson()},
      ),
    );
    return (j['materialId'] as num).toInt();
  }

  @override
  Future<MaterialDetail> material(int materialId) async =>
      MaterialDetail.fromJson(
        _map(await _client.get('/api/v1/materials/$materialId')),
      );

  @override
  Future<MaterialDetail> updateMaterial(
    int materialId,
    Map<String, dynamic> fields,
  ) async => MaterialDetail.fromJson(
    _map(await _client.patch('/api/v1/materials/$materialId', json: fields)),
  );

  @override
  Future<Exploration> createExploration(
    int materialId, {
    String? additionalPrompt,
    String? requestKey,
  }) async {
    final prompt = additionalPrompt?.trim();
    final j = await _client.post(
      '/api/v1/materials/$materialId/explorations',
      json: {
        'externalAiConsent': true,
        if (prompt != null && prompt.isNotEmpty) 'additionalPrompt': prompt,
      },
      headers: {'Idempotency-Key': requestKey ?? _key()},
    );
    return Exploration.fromJson(_map(j));
  }

  @override
  Future<Exploration> exploration(int explorationId, {bool latest = false}) async =>
      Exploration.fromJson(
        _map(await _client.get(
          '/api/v1/explorations/$explorationId',
          query: latest ? {'latest': 'true'} : null,
        )),
      );

  @override
  Future<PlayScene> regenerateScene(
    int explorationId,
    SceneType type, {
    String? additionalPrompt,
  }) async {
    final prompt = additionalPrompt?.trim();
    final j = await _client.post(
      '/api/v1/explorations/$explorationId/scenes/${type.code}/regenerate',
      json: {
        if (prompt != null && prompt.isNotEmpty) 'additionalPrompt': prompt,
      },
      headers: {'Idempotency-Key': _key()},
    );
    return PlayScene.fromJson(_map(j));
  }

  @override
  Future<void> saveExploration(int explorationId) async {
    await _client.post('/api/v1/explorations/$explorationId/save');
  }

  @override
  Future<AuthUser> signup({
    required String email,
    required String companyName,
    required String password,
    required String passwordConfirm,
  }) async => AuthUser.fromJson(
    _map(
      await _client.post(
        '/api/v1/auth/signup',
        json: {
          'email': email.trim(),
          'companyName': companyName.trim(),
          'password': password,
          'passwordConfirm': passwordConfirm,
        },
      ),
    ),
  );

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async => AuthUser.fromJson(
    _map(
      await _client.post(
        '/api/v1/auth/login',
        json: {'email': email.trim(), 'password': password},
      ),
    ),
  );

  @override
  Future<AuthUser?> me() async {
    try {
      return AuthUser.fromJson(_map(await _client.get('/api/v1/auth/me')));
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403) return null;
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    await _client.post('/api/v1/auth/logout');
  }

  @override
  Future<List<MaterialCardInfo>> myMaterials({String? query}) async {
    final q = query?.trim();
    final j = _map(
      await _client.get(
        '/api/v1/me/materials',
        query: {
          'sort': 'latest',
          'page': '0',
          'size': '50',
          if (q != null && q.isNotEmpty) 'q': q,
        },
      ),
    );
    return [for (final m in _list(j['items'])) MaterialCardInfo.fromJson(m)];
  }

  @override
  Future<List<ExplorationItem>> materialExplorations(int materialId) async {
    final j = _map(
      await _client.get('/api/v1/me/materials/$materialId/explorations'),
    );
    return [for (final e in _list(j['items'])) ExplorationItem.fromJson(e)];
  }

  @override
  Future<void> deleteExploration(int explorationId) async {
    await _client.delete('/api/v1/me/explorations/$explorationId');
  }

  @override
  Future<List<int>> deleteExplorations(List<int> explorationIds) async {
    final j = _map(
      await _client.post(
        '/api/v1/me/explorations/bulk-delete',
        json: {'explorationIds': explorationIds},
      ),
    );
    return [
      for (final id in (j['deletedIds'] as List? ?? const []))
        if (id is num) id.toInt(),
    ];
  }

  @override
  Future<int> deleteMaterial(int materialId) async {
    final j = _map(await _client.delete('/api/v1/me/materials/$materialId'));
    return (j['deletedExplorationCount'] as num?)?.toInt() ?? 0;
  }
}

// ---------------------------------------------------------------- Mock

/// 백엔드 없이 화면 흐름을 확인하기 위한 메모리 구현 (새로고침하면 초기화)
class MockZaoneApi implements ZaoneApi {
  MockZaoneApi({this.delay = const Duration(milliseconds: 700)});

  final Duration delay;

  final _images = <String, PickedImage>{};
  final _materials = <int, MaterialDetail>{};
  final _explorations = <int, Exploration>{};
  final _explorationMeta = <int, ExplorationItem>{};
  final _users = <String, (String password, AuthUser user)>{};
  AuthUser? _user;
  var _seq = 1;

  Future<void> _wait([double factor = 1]) =>
      Future<void>.delayed(delay * factor);

  @override
  Future<List<SampleMaterial>> samples() async => LocalSamples.all;

  @override
  Future<SampleMaterial> sample(String sampleId) async {
    final s = LocalSamples.byId(sampleId);
    if (s == null) {
      throw const ApiException(
        status: 404,
        code: 'SAMPLE_NOT_FOUND',
        message: '샘플을 찾을 수 없어요.',
      );
    }
    return s;
  }

  @override
  Future<void> ensureGuestSession() async {}

  @override
  Future<MaterialCategories> categories() async => MaterialCategories.fallback;

  @override
  Future<String> uploadImage(PickedImage image) async {
    await _wait(0.3);
    final id = 'asset-${_seq++}';
    _images[id] = image;
    return id;
  }

  @override
  Future<int> registerMaterial(
    List<String> imageAssetIds,
    MaterialForm form,
  ) async {
    await _wait();
    final id = _seq++;
    _materials[id] = MaterialDetail(
      id: id,
      form: form.copy(),
      localImages: [
        for (final a in imageAssetIds)
          if (_images[a] != null) _images[a]!,
      ],
      createdAt: DateTime.now(),
    );
    return id;
  }

  @override
  Future<MaterialDetail> material(int materialId) async {
    final m = _materials[materialId];
    if (m == null) throw _notFound();
    return m;
  }

  @override
  Future<MaterialDetail> updateMaterial(
    int materialId,
    Map<String, dynamic> fields,
  ) async {
    final m = _materials[materialId];
    if (m == null) throw _notFound();
    final next = MaterialForm.fromJson({...m.form.toJson(), ...fields});
    _materials[materialId] = MaterialDetail(
      id: m.id,
      form: next,
      localImages: m.localImages,
      createdAt: m.createdAt,
    );
    return _materials[materialId]!;
  }

  ApiException _notFound() => const ApiException(
    status: 404,
    code: 'NOT_FOUND',
    message: '결과를 찾을 수 없어요.',
  );

  List<PlayScene> _scenes() => [
    for (final s in LocalSamples.all.first.scenes)
      PlayScene(
        type: s.type,
        title: s.title,
        description: s.description,
        imageAsset: s.imageAsset,
        appliedFeatures: s.appliedFeatures,
        preUseChecks: s.preUseChecks,
      ),
  ];

  @override
  Future<Exploration> createExploration(
    int materialId, {
    String? additionalPrompt,
    String? requestKey,
  }) async {
    if (!_materials.containsKey(materialId)) throw _notFound();
    await _wait(3);
    final id = _seq++;
    final e = Exploration(
      id: id,
      materialId: materialId,
      status: 'COMPLETED',
      saved: false,
      scenes: _scenes(),
    );
    _explorations[id] = e;
    final count = _explorationMeta.values
        .where((m) => _explorations[m.id]?.materialId == materialId)
        .length;
    _explorationMeta[id] = ExplorationItem(
      id: id,
      sequence: count + 1,
      additionalPrompt: additionalPrompt,
      createdAt: DateTime.now(),
    );
    return e;
  }

  @override
  Future<Exploration> exploration(int explorationId, {bool latest = false}) async {
    final e = _explorations[explorationId];
    if (e == null) throw _notFound();
    return e;
  }

  @override
  Future<PlayScene> regenerateScene(
    int explorationId,
    SceneType type, {
    String? additionalPrompt,
  }) async {
    final e = _explorations[explorationId];
    if (e == null) throw _notFound();
    await _wait(2);
    final next = _scenes().firstWhere((s) => s.type == type);
    e.replaceScene(next);
    return next;
  }

  @override
  Future<void> saveExploration(int explorationId) async {
    await _wait();
    if (_user == null) {
      throw const ApiException(
        status: 401,
        code: 'UNAUTHORIZED',
        message: '로그인이 필요해요.',
      );
    }
    final e = _explorations[explorationId];
    if (e == null) throw _notFound();
    e.saved = true;
    final m = _explorationMeta[explorationId];
    if (m != null) {
      _explorationMeta[explorationId] = ExplorationItem(
        id: m.id,
        sequence: m.sequence,
        additionalPrompt: m.additionalPrompt,
        createdAt: m.createdAt,
        savedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<AuthUser> signup({
    required String email,
    required String companyName,
    required String password,
    required String passwordConfirm,
  }) async {
    await _wait();
    final key = email.trim().toLowerCase();
    if (_users.containsKey(key)) {
      throw const ApiException(
        status: 409,
        code: 'EMAIL_ALREADY_REGISTERED',
        message: '이미 가입된 이메일이에요',
      );
    }
    final user = AuthUser(
      id: _seq++,
      email: email.trim(),
      companyName: companyName.trim(),
    );
    _users[key] = (password, user);
    _user = user;
    return user;
  }

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    await _wait();
    final key = email.trim().toLowerCase();
    final found = _users[key];
    if (found != null && found.$1 != password) {
      throw const ApiException(
        status: 401,
        code: 'INVALID_CREDENTIALS',
        message: '이메일 또는 비밀번호가 일치하지 않습니다.',
      );
    }
    // Mock: 처음 보는 이메일도 바로 로그인시킨다.
    final user =
        found?.$2 ??
        AuthUser(id: _seq++, email: email.trim(), companyName: key.split('@').first);
    _users[key] = (password, user);
    _user = user;
    return user;
  }

  @override
  Future<AuthUser?> me() async => _user;

  @override
  Future<void> logout() async => _user = null;

  @override
  Future<List<MaterialCardInfo>> myMaterials({String? query}) async {
    await _wait(0.5);
    final q = query?.trim() ?? '';
    final cards = <MaterialCardInfo>[];
    for (final m in _materials.values) {
      final saved = _explorations.values
          .where((e) => e.materialId == m.id && e.saved)
          .toList();
      if (saved.isEmpty) continue;
      if (q.isNotEmpty && !m.form.name.contains(q)) continue;
      cards.add(
        MaterialCardInfo(
          id: m.id,
          name: m.form.name,
          materialTypes: m.form.materialTypes.toList(),
          explorationCount: saved.length,
          lastExploredAt: _explorationMeta[saved.last.id]?.createdAt,
        ),
      );
    }
    return cards.reversed.toList();
  }

  @override
  Future<List<ExplorationItem>> materialExplorations(int materialId) async {
    await _wait(0.5);
    return [
      for (final e in _explorations.values)
        if (e.materialId == materialId && e.saved) _explorationMeta[e.id]!,
    ].reversed.toList();
  }

  @override
  Future<void> deleteExploration(int explorationId) async {
    await _wait(0.5);
    _explorations.remove(explorationId);
    _explorationMeta.remove(explorationId);
  }

  @override
  Future<List<int>> deleteExplorations(List<int> explorationIds) async {
    for (final id in explorationIds) {
      await deleteExploration(id);
    }
    return explorationIds;
  }

  @override
  Future<int> deleteMaterial(int materialId) async {
    final ids = [
      for (final e in _explorations.values)
        if (e.materialId == materialId) e.id,
    ];
    await deleteExplorations(ids);
    _materials.remove(materialId);
    return ids.length;
  }
}
