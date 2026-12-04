import '../core/image_pick/picked_image.dart';
import 'models.dart';

/// 이번 방문에서 받은 결과를 잠시 들고 있는다 (화면 이동 시 다시 부르지 않도록).
/// 새로고침하면 비워지고, 그때는 서버에서 다시 불러온다.
///
/// 저장된 탐색은 서버가 '저장한 장면'을 기준으로 보여주므로 캐시에서 꺼내지 않고
/// 항상 다시 불러온다. 로그인 · 로그아웃 · 삭제 때는 [clear] / [evict]로 비운다.
///
/// 서버 이미지는 유효기간이 있는 주소(presigned URL)라서, [urlLifetime]이 지난
/// 캐시는 오래된 것으로 보고 서버에서 새 주소를 다시 받는다.
abstract final class SessionCache {
  /// 이미지 주소를 믿고 쓰는 시간 (서버 presigned URL 유효기간보다 짧게)
  static const urlLifetime = Duration(minutes: 10);

  static final explorations = <int, Exploration>{};
  static final materials = <int, MaterialDetail>{};

  /// 방금 올린 사진 (서버 이미지 주소가 만료돼도 보여줄 수 있게)
  static final photos = <int, List<PickedImage>>{};

  /// 내 탐색 기록 화면의 썸네일용
  static final materialFutures = <int, Future<MaterialDetail>>{};
  static final explorationFutures = <int, Future<Exploration>>{};

  static final _storedAt = <String, DateTime>{};

  static bool _fresh(String key) {
    final t = _storedAt[key];
    return t != null && DateTime.now().difference(t) < urlLifetime;
  }

  static void _touch(String key) => _storedAt[key] = DateTime.now();

  /// 이미지 주소가 아직 유효한 캐시만 돌려준다.
  static Exploration? freshExploration(int id) =>
      _fresh('e$id') ? explorations[id] : null;

  static MaterialDetail? freshMaterial(int id) =>
      _fresh('m$id') ? materials[id] : null;

  static void putExploration(Exploration e) {
    explorations[e.id] = e;
    _touch('e${e.id}');
  }

  static void putMaterial(MaterialDetail m) {
    materials[m.id] = m;
    _touch('m${m.id}');
  }

  /// 내 탐색 기록 썸네일 요청 — 오래되면 다시 요청한다.
  static Future<MaterialDetail> materialFuture(
    int id,
    Future<MaterialDetail> Function() load,
  ) {
    if (!_fresh('mf$id') || !materialFutures.containsKey(id)) {
      materialFutures[id] = load();
      _touch('mf$id');
    }
    return materialFutures[id]!;
  }

  static Future<Exploration> explorationFuture(
    int id,
    Future<Exploration> Function() load,
  ) {
    if (!_fresh('ef$id') || !explorationFutures.containsKey(id)) {
      explorationFutures[id] = load();
      _touch('ef$id');
    }
    return explorationFutures[id]!;
  }

  /// 계정이 바뀌면 이전 계정의 결과가 보이지 않게 비운다.
  static void clear({bool photos = false}) {
    explorations.clear();
    materials.clear();
    materialFutures.clear();
    explorationFutures.clear();
    _storedAt.clear();
    if (photos) SessionCache.photos.clear();
  }

  static void evictExploration(int id) {
    explorations.remove(id);
    explorationFutures.remove(id);
    _storedAt
      ..remove('e$id')
      ..remove('ef$id');
  }

  static void evictMaterial(int id) {
    materials.remove(id);
    materialFutures.remove(id);
    photos.remove(id);
    _storedAt
      ..remove('m$id')
      ..remove('mf$id');
  }
}
