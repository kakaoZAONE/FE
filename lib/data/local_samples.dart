import '../pages/home/home_assets.dart';
import 'models.dart';

/// 공개 샘플 4종 — API가 없을 때(Mock)와 샘플 이미지에 쓰는 앱 내장 데이터
///
/// 종이관은 Figma A2 · A3 예시 문구를 그대로 쓴다.
/// 해외 실제 사례는 서비스 정책상 넣지 않는다.
abstract final class LocalSamples {
  static PlayScene _scene(
    SceneType type,
    String title,
    String description,
    String image, {
    List<String> features = const [],
    List<String> checks = const [],
  }) => PlayScene(
    type: type,
    title: title,
    description: description,
    imageAsset: image,
    appliedFeatures: features,
    preUseChecks: checks,
  );

  static final all = <SampleMaterial>[
    SampleMaterial(
      id: 'paper-tube',
      name: '종이관',
      coverAsset: HomeAssets.paperTube[0],
      form: MaterialForm(
        name: '종이관',
        previousUse: '원단을 감는 데 쓰여요',
        description: '섬유 제조사 · 원단을 감는 데 쓰고 남은 지관',
        materialTypes: {'종이·판지'},
        shapes: {'원통·관형'},
        features: {'속이 비어 있음', '가벼움', '쌓을 수 있음', '단단함'},
        sizeThickness: '지름 약 8cm, 길이 30~60cm, 두께 약 3mm',
        color: '갈색',
        intendedActivity: '놀이 프로그램에 활용할 수 있는 놀이 교구 및 활동 아이디어',
        constraints: '습기에 약하고 눌리면 형태가 변형될 수 있어요',
      ),
      scenes: [
        _scene(
          SceneType.explore,
          '관으로 소리 주고받기',
          '여러 개의 종이관을 길게 이어 양 끝에서 말하고 들으며 놀아요.',
          HomeAssets.paperTube[1],
          features: ['속이 빈 원통', '이어 붙이기 쉬움'],
          checks: ['연결 부위 테이프 마감'],
        ),
        _scene(
          SceneType.transform,
          '빛 테이블 위 원의 패턴 만들기',
          '종이관을 짧게 잘라 고리로 만들고, 빛 테이블 위에 늘어놓아 겹치는 원과 그림자를 관찰해요.',
          HomeAssets.paperTube[2],
          features: ['단면이 원형', '자르기 쉬움'],
          checks: ['절단 작업은 교사가 사전 준비'],
        ),
        _scene(
          SceneType.combine,
          '벽을 따라 흐르는 구슬 길 놀이',
          '반으로 가른 종이관을 벽에 비스듬히 이어 붙여 구슬이 굴러가는 길을 함께 만들어요.',
          HomeAssets.paperTube[3],
          features: ['길이가 다양함', '반으로 가르기 쉬움'],
          checks: ['구슬 크기(삼킴 위험) 확인'],
        ),
      ],
    ),
    SampleMaterial(
      id: 'zipper-scraps',
      name: '지퍼 자투리',
      coverAsset: HomeAssets.zipper[0],
      form: MaterialForm(
        name: '지퍼 자투리',
        previousUse: '의류 봉제 공정에서 남았어요',
        description: '의류 봉제 공정',
        materialTypes: {'섬유·원단', '금속'},
        shapes: {'실·끈형'},
        features: {'잘 휘어짐', '서로 끼울 수 있음', '표면에 요철이 있음'},
      ),
      scenes: [
        _scene(
          SceneType.explore,
          '지퍼의 색과 길이 탐색하기',
          '색과 길이가 다른 지퍼 자투리를 늘어놓고 차이를 비교해 봐요.',
          HomeAssets.zipper[1],
        ),
        _scene(
          SceneType.transform,
          '지퍼를 연결해 패턴 만들기',
          '지퍼를 나란히 놓거나 이어 붙여 반복되는 선과 패턴을 만들어 봐요.',
          HomeAssets.zipper[2],
        ),
        _scene(
          SceneType.combine,
          '천과 지퍼로 구성하기',
          '천 조각과 지퍼 자투리를 함께 배치해 새로운 형태를 구성해요.',
          HomeAssets.zipper[3],
        ),
      ],
    ),
    SampleMaterial(
      id: 'plastic-caps',
      name: '플라스틱 병뚜껑',
      coverAsset: HomeAssets.bottleCap[0],
      form: MaterialForm(
        name: '플라스틱 병뚜껑',
        previousUse: '음료 병을 닫는 데 쓰여요',
        description: '플라스틱 제조 · 불량 공정',
        materialTypes: {'플라스틱'},
        shapes: {'조각형'},
        features: {'단단함', '가벼움', '쌓을 수 있음'},
      ),
      scenes: [
        _scene(
          SceneType.explore,
          '색과 크기로 패턴 만들기',
          '색과 크기가 다른 병뚜껑을 분류하고 반복되는 무늬를 만들어 봐요.',
          HomeAssets.bottleCap[1],
        ),
        _scene(
          SceneType.transform,
          '굴리며 움직임 관찰하기',
          '병뚜껑을 굴려 보며 표면과 놓는 방향에 따라 움직임이 달라지는지 관찰해요.',
          HomeAssets.bottleCap[2],
        ),
        _scene(
          SceneType.combine,
          '뚜껑을 모아 형태 구성하기',
          '병뚜껑을 모아 배열하고 서로 다른 형태를 만들어 봐요.',
          HomeAssets.bottleCap[3],
        ),
      ],
    ),
    SampleMaterial(
      id: 'packaging-cushion',
      name: '포장 완충재',
      coverAsset: HomeAssets.cushion[0],
      form: MaterialForm(
        name: '포장 완충재',
        previousUse: '가전제품 포장에 쓰여요',
        description: '가전제품 포장',
        materialTypes: {'스펀지·폼'},
        shapes: {'블록형'},
        features: {'부드러움', '가벼움', '쌓을 수 있음'},
      ),
      scenes: [
        _scene(
          SceneType.explore,
          '완충재의 모양과 촉감 살펴보기',
          '완충재의 모양과 촉감을 살펴보고 서로 다른 부분을 찾아봐요.',
          HomeAssets.cushion[1],
        ),
        _scene(
          SceneType.transform,
          '쌓아서 구조 만들기',
          '완충재 조각을 쌓고 배치해 균형을 잡으며 구조물을 구성해요.',
          HomeAssets.cushion[2],
        ),
        _scene(
          SceneType.combine,
          '구슬이 지나가는 길 구성하기',
          '포장 완충재를 다른 재료와 함께 놓아 구슬이 지나갈 길을 구성해요.',
          HomeAssets.cushion[3],
        ),
      ],
    ),
  ];

  static SampleMaterial? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// 장면 이미지 대체용 (서버 이미지를 못 불러올 때)
  static String? sceneAsset(String sampleId, SceneType type) =>
      byId(sampleId)?.scenes.firstWhere((s) => s.type == type).imageAsset;
}
