import '../core/image_pick/picked_image.dart';
import 'models.dart';

/// 이번 방문에서 받은 결과를 잠시 들고 있는다 (화면 이동 시 다시 부르지 않도록).
/// 새로고침하면 비워지고, 그때는 서버에서 다시 불러온다.
abstract final class SessionCache {
  static final explorations = <int, Exploration>{};
  static final materials = <int, MaterialDetail>{};

  /// 방금 올린 사진 (서버 이미지 주소가 만료돼도 보여줄 수 있게)
  static final photos = <int, List<PickedImage>>{};
}
