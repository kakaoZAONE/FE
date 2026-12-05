import '../core/image_pick/picked_image.dart';

/// 놀이 방향 3가지 (백엔드 sceneType: EXPLORE · TRANSFORM · COMBINE)
enum SceneType {
  explore('EXPLORE', '탐색'),
  transform('TRANSFORM', '변형'),
  combine('COMBINE', '조합');

  const SceneType(this.code, this.label);

  final String code;
  final String label;

  static SceneType? parse(String? code) {
    for (final t in values) {
      if (t.code == code?.toUpperCase()) return t;
    }
    return null;
  }
}

List<String> _strings(Object? v) =>
    v is List ? v.whereType<String>().toList() : const <String>[];

String _string(Object? v) => v is String ? v : '';

/// 소재 정보 (B2 입력 · 결과 화면 '소재 정보' · 샘플 예시 공통)
///
/// 선택지 값은 백엔드 고정값(`/material-categories`)을 그대로 주고받는다.
class MaterialForm {
  MaterialForm({
    this.name = '',
    this.previousUse = '',
    this.sizeThickness = '',
    this.color = '',
    this.intendedActivity = '',
    this.constraints = '',
    this.description = '',
    Set<String>? materialTypes,
    Set<String>? shapes,
    Set<String>? features,
    this.materialTypeOther = '',
    this.shapeOther = '',
    this.featureOther = '',
  }) : materialTypes = materialTypes ?? <String>{},
       shapes = shapes ?? <String>{},
       features = features ?? <String>{};

  String name;
  String previousUse;
  String sizeThickness;
  String color;
  String intendedActivity;
  String constraints;

  /// 백엔드 필수값. 화면에 따로 입력칸이 없어 기존 쓰임(없으면 소재 이름)으로 채운다.
  String description;
  final Set<String> materialTypes;
  final Set<String> shapes;
  final Set<String> features;
  String materialTypeOther;
  String shapeOther;
  String featureOther;

  /// 선택지 '기타'
  static const other = '기타';

  /// B2 '다음'을 누를 수 있는지 (Figma: 소재 이름 · 기존 쓰임만 필수, 나머지는 선택)
  /// '기타'를 골랐으면 그 내용은 적어야 한다.
  bool get isComplete =>
      name.trim().isNotEmpty &&
      previousUse.trim().isNotEmpty &&
      (!materialTypes.contains(other) || materialTypeOther.trim().isNotEmpty) &&
      (!shapes.contains(other) || shapeOther.trim().isNotEmpty);

  bool get hasInput =>
      name.isNotEmpty ||
      previousUse.isNotEmpty ||
      sizeThickness.isNotEmpty ||
      color.isNotEmpty ||
      intendedActivity.isNotEmpty ||
      constraints.isNotEmpty ||
      materialTypes.isNotEmpty ||
      shapes.isNotEmpty ||
      features.isNotEmpty;

  String get resolvedDescription {
    final d = description.trim().isNotEmpty
        ? description.trim()
        : (previousUse.trim().isNotEmpty ? previousUse.trim() : name.trim());
    return d.length > 300 ? d.substring(0, 300) : d;
  }

  Map<String, dynamic> toJson() {
    String? nz(String v) => v.trim().isEmpty ? null : v.trim();
    final map = <String, dynamic>{
      'description': resolvedDescription,
      'name': nz(name),
      'previousUse': nz(previousUse),
      'materialTypes': materialTypes.toList(),
      'materialTypeOther': materialTypes.contains(other)
          ? nz(materialTypeOther)
          : null,
      'shapes': shapes.toList(),
      'shapeOther': shapes.contains(other) ? nz(shapeOther) : null,
      'sizeThickness': nz(sizeThickness),
      'color': nz(color),
      'features': features.toList(),
      'featureOther': features.contains(other) ? nz(featureOther) : null,
      'intendedActivity': nz(intendedActivity),
      'constraints': nz(constraints),
    };
    map.removeWhere((_, v) => v == null);
    return map;
  }

  factory MaterialForm.fromJson(Map<String, dynamic> j) => MaterialForm(
    name: _string(j['name']),
    previousUse: _string(j['previousUse']),
    sizeThickness: _string(j['sizeThickness']),
    color: _string(j['color']),
    intendedActivity: _string(j['intendedActivity']),
    constraints: _string(j['constraints']),
    description: _string(j['description']),
    materialTypes: _strings(j['materialTypes']).toSet(),
    shapes: _strings(j['shapes']).toSet(),
    features: _strings(j['features']).toSet(),
    materialTypeOther: _string(j['materialTypeOther']),
    shapeOther: _string(j['shapeOther']),
    featureOther: _string(j['featureOther']),
  );

  MaterialForm copy() => MaterialForm.fromJson(toJson())
    ..description = description;
}

/// 소재 분류 선택지 (백엔드 `/material-categories`와 같은 값)
class MaterialCategories {
  const MaterialCategories({
    required this.materialTypes,
    required this.shapes,
    required this.features,
  });

  final List<String> materialTypes;
  final List<String> shapes;
  final List<String> features;

  /// 백엔드 고정 선택지 (2026-11-29 기획 확정값)
  static const fallback = MaterialCategories(
    materialTypes: [
      '종이·판지', '섬유·원단', '목재', '플라스틱', '금속', '유리', '고무', //
      '스펀지·폼', '복합소재', '기타', '모름',
    ],
    shapes: [
      '판·판재형', '시트·원단형', '원통·관형', '블록형', '조각형', '실·끈형', //
      '비정형', '기타', '모름',
    ],
    features: [
      '잘 휘어짐', '잘 늘어남', '부드러움', '속이 비어 있음', '표면에 요철이 있음', //
      '가벼움', '서로 끼울 수 있음', '쌓을 수 있음', '단단함', '빛이 통과함', //
      '기타', '모름',
    ],
  );

  factory MaterialCategories.fromJson(Map<String, dynamic> j) =>
      MaterialCategories(
        materialTypes: _strings(j['materialTypes']),
        shapes: _strings(j['shapes']),
        features: _strings(j['features']),
      );

  /// 물성 선택지는 화면에서 말하듯이 보여준다 (Figma B2 칩 문구).
  static const featureLabels = {
    '잘 휘어짐': '잘 휘어져요',
    '잘 늘어남': '잘 늘어나요',
    '부드러움': '부드러워요',
    '속이 비어 있음': '속이 비어있어요',
    '표면에 요철이 있음': '거칠거칠해요',
    '가벼움': '가벼워요',
    '서로 끼울 수 있음': '서로 끼울 수 있어요',
    '쌓을 수 있음': '쌓을 수 있어요',
    '단단함': '단단해요',
    '빛이 통과함': '빛이 통과해요',
  };

  static String featureLabel(String value) => featureLabels[value] ?? value;
}

/// 놀이 장면 한 개
class PlayScene {
  PlayScene({
    required this.type,
    this.status = 'SUCCESS',
    this.title = '',
    this.description = '',
    this.usageFrom,
    this.usageTo,
    this.appliedFeatures = const [],
    this.combinedMaterials = const [],
    this.playExtensions = const [],
    this.preUseChecks = const [],
    this.imageUrl,
    this.imageAsset,
    this.imageCaption,
    this.errorMessage,
    this.retryable = true,
  });

  final SceneType type;
  final String status;
  final String title;
  final String description;
  final String? usageFrom;
  final String? usageTo;
  final List<String> appliedFeatures;
  final List<String> combinedMaterials;
  final List<String> playExtensions;
  final List<String> preUseChecks;

  /// 서버 이미지 (presigned URL)
  final String? imageUrl;

  /// 앱에 포함된 이미지 (샘플 · Mock)
  final String? imageAsset;
  final String? imageCaption;
  final String? errorMessage;
  final bool retryable;

  bool get isInProgress => status == 'PENDING' || status == 'PROCESSING';

  bool get isSuccess => status == 'SUCCESS';

  factory PlayScene.fromJson(Map<String, dynamic> j, {String? fallbackAsset}) {
    final usage = j['usageTransition'];
    final error = j['error'];
    return PlayScene(
      type: SceneType.parse(j['sceneType'] as String?) ?? SceneType.explore,
      status: j['status'] as String? ?? 'SUCCESS',
      title: _string(j['title']),
      description: _string(j['description']),
      usageFrom: usage is Map ? usage['from'] as String? : null,
      usageTo: usage is Map ? usage['to'] as String? : null,
      appliedFeatures: _strings(j['appliedFeatures']),
      combinedMaterials: _strings(j['combinedMaterials']),
      playExtensions: _strings(j['playExtensions']),
      preUseChecks: _strings(j['preUseChecks']),
      imageUrl: j['imageUrl'] as String?,
      imageAsset: fallbackAsset,
      imageCaption: j['imageCaption'] as String?,
      errorMessage: error is Map ? error['message'] as String? : null,
      retryable: error is Map ? error['retryable'] != false : true,
    );
  }
}

/// 탐색 결과 (C1)
class Exploration {
  Exploration({
    required this.id,
    required this.materialId,
    required this.status,
    required this.saved,
    required this.scenes,
  });

  final int id;
  final int materialId;

  /// COMPLETED · PARTIAL_SUCCESS · FAILED
  final String status;
  bool saved;
  final List<PlayScene> scenes;

  bool get isInProgress =>
      status == 'PENDING' ||
      status == 'PROCESSING' ||
      scenes.any((scene) => scene.isInProgress);

  PlayScene? scene(SceneType type) {
    for (final s in scenes) {
      if (s.type == type) return s;
    }
    return null;
  }

  bool get allSuccess =>
      SceneType.values.every((t) => scene(t)?.isSuccess ?? false);

  void replaceScene(PlayScene next) {
    final i = scenes.indexWhere((s) => s.type == next.type);
    if (i >= 0) {
      scenes[i] = next;
    } else {
      scenes.add(next);
    }
  }

  factory Exploration.fromJson(Map<String, dynamic> j) => Exploration(
    id: (j['explorationId'] as num).toInt(),
    materialId: (j['materialId'] as num).toInt(),
    status: j['status'] as String? ?? 'COMPLETED',
    saved: j['saved'] == true,
    scenes: [
      for (final s in (j['scenes'] as List? ?? const []))
        if (s is Map<String, dynamic>) PlayScene.fromJson(s),
    ],
  );
}

/// 등록한 소재 상세
class MaterialDetail {
  MaterialDetail({
    required this.id,
    required this.form,
    this.imageUrls = const [],
    this.localImages = const [],
    this.createdAt,
  });

  final int id;
  final MaterialForm form;
  final List<String> imageUrls;

  /// 이번 방문에서 올린 사진 (서버 이미지가 없을 때 대신 보여준다)
  final List<PickedImage> localImages;
  final DateTime? createdAt;

  factory MaterialDetail.fromJson(Map<String, dynamic> j) {
    final images = [
      for (final i in (j['images'] as List? ?? const []))
        if (i is Map<String, dynamic>) i,
    ]..sort(
        (a, b) => ((a['sortOrder'] as num?) ?? 0).compareTo(
          (b['sortOrder'] as num?) ?? 0,
        ),
      );
    return MaterialDetail(
      id: (j['materialId'] as num).toInt(),
      form: MaterialForm.fromJson(j),
      imageUrls: [
        for (final i in images)
          if (i['imageUrl'] is String) i['imageUrl'] as String,
      ],
      createdAt: DateTime.tryParse(_string(j['createdAt']))?.toLocal(),
    );
  }
}

/// 내 탐색 기록 — 소재 카드 (D2)
class MaterialCardInfo {
  const MaterialCardInfo({
    required this.id,
    required this.name,
    required this.materialTypes,
    required this.explorationCount,
    this.lastExploredAt,
  });

  final int id;
  final String name;
  final List<String> materialTypes;
  final int explorationCount;
  final DateTime? lastExploredAt;

  factory MaterialCardInfo.fromJson(Map<String, dynamic> j) => MaterialCardInfo(
    id: (j['materialId'] as num).toInt(),
    name: _string(j['name']),
    materialTypes: _strings(j['materialTypes']),
    explorationCount: (j['explorationCount'] as num?)?.toInt() ?? 0,
    lastExploredAt: DateTime.tryParse(_string(j['lastExploredAt']))?.toLocal(),
  );
}

/// 소재별 탐색 기록 한 줄 (D3)
class ExplorationItem {
  const ExplorationItem({
    required this.id,
    required this.sequence,
    this.additionalPrompt,
    this.createdAt,
    this.savedAt,
    this.status = 'COMPLETED',
  });

  final int id;
  final int sequence;
  final String? additionalPrompt;
  final DateTime? createdAt;
  final DateTime? savedAt;
  final String status;

  factory ExplorationItem.fromJson(Map<String, dynamic> j) => ExplorationItem(
    id: (j['explorationId'] as num).toInt(),
    sequence: (j['sequence'] as num?)?.toInt() ?? 1,
    additionalPrompt: j['additionalPrompt'] as String?,
    createdAt: DateTime.tryParse(_string(j['createdAt']))?.toLocal(),
    savedAt: DateTime.tryParse(_string(j['savedAt']))?.toLocal(),
    status: j['status'] as String? ?? 'COMPLETED',
  );
}

/// 공개 샘플 (A2 · A3)
class SampleMaterial {
  const SampleMaterial({
    required this.id,
    required this.name,
    required this.coverAsset,
    required this.form,
    required this.scenes,
    this.coverUrl,
  });

  final String id;
  final String name;
  final String coverAsset;
  final String? coverUrl;
  final MaterialForm form;
  final List<PlayScene> scenes;
}

/// 로그인한 기업 계정
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.companyName,
  });

  final int id;
  final String email;
  final String companyName;

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
    id: (j['companyId'] as num?)?.toInt() ?? 0,
    email: _string(j['email']),
    companyName: _string(j['companyName']),
  );
}

String formatDate(DateTime? d, {String sep = '.'}) {
  if (d == null) return '';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}$sep${two(d.month)}$sep${two(d.day)}';
}

String formatDateTime(DateTime? d) {
  if (d == null) return '';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${formatDate(d)} ${two(d.hour)}:${two(d.minute)}';
}

/// 받침에 따라 조사를 붙인다. josa('종이관', '은', '는') → '종이관은'
String josa(String word, String withFinal, String withoutFinal) {
  if (word.isEmpty) return word;
  final c = word.codeUnitAt(word.length - 1);
  final hasFinal = c >= 0xAC00 && c <= 0xD7A3 && (c - 0xAC00) % 28 != 0;
  return '$word${hasFinal ? withFinal : withoutFinal}';
}
