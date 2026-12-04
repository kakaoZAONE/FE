import '../core/image_pick/picked_image.dart';
import 'models.dart';

/// 이번 방문에서 받은 결과를 잠시 들고 있는다 (화면 이동 시 다시 부르지 않도록).
/// 새로고침하면 비워지고, 그때는 서버에서 다시 불러온다.
///
/// 저장된 탐색은 서버가 '저장한 장면'을 기준으로 보여주므로 캐시에서 꺼내지 않고
/// 항상 다시 불러온다. 로그인 · 로그아웃 · 삭제 때는 [clear] / [evict]로 비운다.
abstract final class SessionCache {
  static final explorations = <int, Exploration>{};
  static final materials = <int, MaterialDetail>{};

  /// 방금 올린 사진 (서버 이미지 주소가 만료돼도 보여줄 수 있게)
  static final photos = <int, List<PickedImage>>{};

  /// 내 탐색 기록 화면의 썸네일용
  static final materialFutures = <int, Future<MaterialDetail>>{};
  static final explorationFutures = <int, Future<Exploration>>{};

  /// 계정이 바뀌면 이전 계정의 결과가 보이지 않게 비운다.
  static void clear({bool photos = false}) {
    explorations.clear();
    materials.clear();
    materialFutures.clear();
    explorationFutures.clear();
    if (photos) SessionCache.photos.clear();
  }

  static void evictExploration(int id) {
    explorations.remove(id);
    explorationFutures.remove(id);
  }

  static void evictMaterial(int id) {
    materials.remove(id);
    materialFutures.remove(id);
    photos.remove(id);
  }
}
