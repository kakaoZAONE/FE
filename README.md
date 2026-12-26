<div align="center">

<a href="https://kakaozaone.site"><img src="assets/images/home/hero.png" width="100%" alt="종이관과 천으로 만든 놀이터에서 노는 아이들" /></a>

# 자원도감 Frontend

기업이 가진 소재로 어떤 놀이가 가능한지 보여주는 서비스, **자원도감**의 웹 화면입니다.

[![서비스 바로가기](https://img.shields.io/badge/서비스_바로가기-kakaozaone.site-7C6BC4?style=for-the-badge)](https://kakaozaone.site)

![Flutter](https://img.shields.io/badge/Flutter_Web-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![Vercel](https://img.shields.io/badge/Vercel-000000?style=flat-square&logo=vercel&logoColor=white)

[프로젝트 소개](https://github.com/kakaoZAONE) · [Backend](https://github.com/kakaoZAONE/loopers-commerce) · [AI](https://github.com/chaeyeoniklmw/kakao_ai)

</div>

<br />

## 주요 화면

**소재 정보 입력**

자원(ZAONE)이 실제로 쓰는 문의 폼의 구조를 따랐습니다. 필수 입력은 소재 이름과 기존 쓰임, 두 가지입니다.

<img src="docs/images/material-form.jpg" width="100%" alt="소재 이름, 기존 쓰임, 재질, 형태 등을 입력하는 화면" />

**탐색 결과**

결과를 PDF로 받아 사내에 공유하고, 자원에 문의하는 데까지 이어집니다.

<img src="docs/images/result.jpg" width="100%" alt="종이관 탐색 결과에서 다시 탐색, PDF로 받기, 저장하기, 자원에 문의하기를 고르는 화면" />

| 주소 | 화면 |
| --- | --- |
| `/` | 메인 |
| `/samples/:id` | 샘플 소재 (종이관 · 지퍼 · 병뚜껑 · 완충재) |
| `/samples/:id/scenes` | 샘플 놀이 장면 |
| `/register` | 내 소재 등록 |
| `/result/:explorationId` | 탐색 결과 |
| `/my/history` | 내 탐색 기록 |
| `/my/history/:materialId` | 소재별 탐색 기록 |
| `/guide` · `/about` · `/data-policy` | 이용 안내 · 소개 · 데이터 처리 안내 |
| `/signup` | 회원가입 |

<br />

## 실행하기

Flutter stable (Dart 3.12.2 이상)이 필요합니다.

```bash
git clone https://github.com/kakaoZAONE/FE.git
cd FE
flutter pub get
```

**백엔드 없이 화면만 보기**: `API_BASE_URL`을 주지 않으면 목 데이터로 동작합니다.

```bash
flutter run -d chrome
```

**로컬 백엔드에 연결하기**: 백엔드 CORS에 등록된 3000번 포트로 띄웁니다.

```bash
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://localhost:8080
```

**테스트**

```bash
flutter test
```

<br />

## 폴더 구조

```text
lib
├── app        라우팅
├── core       API 클라이언트, 사진 선택, 인쇄 등 공통 기능
├── data       모델, 백엔드 API, 샘플 데이터
├── features   소재 등록, 결과, 탐색 기록, 샘플, 로그인, PDF 리포트
├── pages      메인, 이용 안내, 소개, 데이터 처리 안내
├── theme      색상, 글자 스타일
└── widgets    공통 위젯
```

<br />

## 구현하면서 신경 쓴 것

- **기다리는 동안 진행 상태 보여주기**: AI 생성은 시간이 걸려서, 결과가 나올 때까지 4초마다 상태를 확인하고 진행 표시를 띄웁니다.
- **중복 생성 막기**: 다시 탐색이나 장면 다시 만들기를 연달아 눌러도 요청이 두 번 가지 않습니다.
- **PDF는 화면에서 바로**: 서버를 거치지 않고 브라우저 인쇄 기능으로 만듭니다. AI가 만든 가상 장면이라는 안내도 함께 들어갑니다.
- **사진은 저장소로 바로 업로드**: 백엔드에서 받은 업로드 주소로 직접 올립니다. JPG·PNG, 장당 10MB, 최대 5장입니다.
- **폰트 용량 줄이기**: 화면에 쓰인 글자만 남긴 폰트를 씁니다. 새 문구를 넣었다면 `tool/subset_fonts.sh`를 다시 실행해 주세요.

<br />

## 배포

`main`에 반영되면 Vercel이 `tool/vercel_build.sh`로 빌드해 [kakaozaone.site](https://kakaozaone.site)에 배포합니다. `/api` 요청은 `vercel.json` 설정에 따라 백엔드로 전달됩니다.

<br />

## 만든 사람

**Frontend** 박지현 · 김도연 · 김은지 / **Design** 이수민

서울여자대학교 RE:PLAY · 카카오 테크포임팩트 캠퍼스 2026-2
