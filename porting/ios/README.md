# EDOPro 한국어 iOS 포팅

카드 데이터와 번역의 연결 오류를 수정한 build 11의 컴파일·서명·IPA 패키징을 완료했습니다. 정규·델타 패치, 터치 보정·인게임 화면 배율 200%·기본 덱 삭제 수정은 유지합니다. 보고된 LiveContainer 신규 설치 기기에서의 최종 확인은 아직 필요합니다.

- [IPA 다운로드](https://github.com/kkfromkor/edopro-ios-korean/releases/download/ios-korean-11/EDOPro-Korean-arm64.ipa) (135,162,899 bytes)
- [성공한 빌드](https://github.com/kkfromkor/edopro-ios-korean/actions/runs/48318761238), 소스 `47abd255f47c01f21b99bab561d0a4a195af4e5a`
- SHA-256: `6d040de0a2fb16a1523dcb64e0eee8fc78b6313e7ea315ad5bf717c2fcf054e3`
- Apple Foundation 덱 저장소·번역 업데이트 검사, C++ 터치 좌표·번역 필드 병합 검사, 리소스 21,446개, 통합 검사 6개, ARM64/iPhoneOS 바이너리·시스템 라이브러리 의존성·서명 존재·IPA 내 모든 리소스 해시 검사 통과
- 정규·델타 DB 26개 원본 해시 일치. 한글 이름이 있는 ID 19,399개, 한국어 필드 63,030개 유지, 병합 중 한국어 필드 누락 0개. 백아 11개 ID의 이름·효과 번역 확인

Windows 로컬에서도 동일한 리소스 통합 검사 6개와 Python 구문·`git diff --check`를 통과했습니다. 현대 한글 11,172자를 모두 지원하는 폰트를 포함합니다.

## 카드 이름·효과 표시 회귀 검사

이전 검사는 파일 해시와 Python으로 합친 번역을 확인했으나, 실제 클라이언트의 카드-번역 연결까지 실행하지 않았습니다. `DataManager`의 중복 인덱스는 카드 데이터가 아직 없는 상태에서 언어를 재적용하면 비어 있는 번역 포인터를 남길 수 있었습니다. 이후 카드 DB가 도착해도 영어 원본을 사용했습니다. 이 인덱스를 없애고 카드와 번역 맵을 ID로 직접 연결하도록 수정했습니다.

`run_data_manager_test.sh`는 build 8의 공개 소스와 현재 소스를 각각 컴파일합니다. 실제 SQLite 파서, UTF 디코더, `GetName`, `GetText`, `GetDesc`, 검색 결과용 `GetStrings`를 실행합니다. 동일한 테스트에서 이전 로더의 카드 `101403012` 영어 표시를 재현하고, 현재 로더의 한국어 63,030개 필드 보존을 확인했습니다. 카드 DB 선행 로드, 영어 DB 재갱신, 언어 재선택, 언어 재적용 뒤 카드 DB 지연 도착을 검사합니다. 테스트용 영어 카드 DB는 IPA에 포함하지 않습니다. 이 재현은 보고된 실기기의 발생 경로까지 확정한 것은 아닙니다.

## 가져온 소스

- EDOPro: https://github.com/edo9300/edopro (`origin`)
- 듀얼 엔진과 Lua: 기존 `ocgcore` 재귀 서브모듈
- 한국어 카드 DB/메뉴: https://github.com/Team-AllYGOPro/edopro-korean (`localization/korean`)
- 한국어 델타 패치: https://github.com/Team-AllYGOPro/edopro-korean-delta (`localization/korean-delta`)
- 공식 배포 리소스: https://github.com/ProjectIgnis/Distribution (`porting/ios/distribution`)
- 한국어 폰트: https://github.com/notofonts/noto-cjk, 커밋 `165c01b46ea533872e002e0785ff17e44f6d97d8`, `Sans/OTF/Korean/NotoSansCJKkr-Regular.otf`

한국어 패치는 정규 `d3c2b19`와 델타 `3a11ad1` 커밋의 모든 DB를 포함합니다. 정규 6개와 델타 20개를 파일 제외 없이 복사하며, 델타에는 `zz-delta-` 접두사를 붙여 파일명 충돌을 피하고 정규 패치 다음에 읽습니다. 러시·선행 공개 카드와 `-en` 파일에 들어 있는 한국어도 포함합니다. 카드의 게임 규칙은 공식 DB에서 읽고 한국어 DB는 언어팩으로 읽습니다. 양쪽 원본 라이선스도 리소스에 함께 복사합니다.

한국어에서는 카드 이름·효과·16개 선택 문구를 항목별로 합칩니다. 뒤에 읽는 파일의 빈칸 또는 영어가 이미 있는 한국어를 지우지 않으며, 새로운 한국어 번역은 반영합니다. 모든 원본 DB의 해시와 병합 후 한글 필드 유지 여부, 백아 11개 ID의 이름·효과를 검증합니다. 카드 ID에는 대체/선행 ID가 포함되므로 서로 다른 카드 장수나 전체 번역 완성률을 뜻하지 않습니다. 원본 패치 자체에 없는 번역을 만들어 추가하지는 않습니다.

## 로컬 리소스 준비

저장소 루트에서 Python 3.9 이상으로 실행합니다. 별도 Python 패키지는 필요하지 않습니다.

```powershell
git submodule update --init --recursive
python porting/ios/prepare_resources.py
```

결과: `build/ios-korean/EDOProResources/`

현재 Windows 작업 환경에서는 다음 명령으로 설치된 Python(또는 Codex에 포함된 Python)을 찾아 리소스 준비와 검증을 함께 실행할 수 있습니다.

```powershell
& ./porting/ios/prepare.ps1
# 리소스가 이미 준비된 경우 검증만 실행
& ./porting/ios/prepare.ps1 -VerifyOnly
```

- 공식 텍스처, 설정, 카드 DB, 카드 스크립트, 덱, 사운드와 퍼즐
- `config/languages/Korean/`: 정규 6개 + 델타 20개 DB, `strings.conf`, 양쪽 라이선스와 패치 명세
- 한국어 기본 언어 설정과 Noto Sans CJK KR 폰트
- 정규와 델타 한국어 저장소에서 번역을 갱신하는 언어 저장소 설정
- 원본 커밋과 파일 SHA-256을 기록한 `resource-manifest.json`

준비 스크립트는 생성 폴더만 다시 만들며 소스 서브모듈은 수정하지 않습니다. SQLite 무결성, 한국어 카드 이름/메뉴, 현대 한글 11,172자의 폰트 수록 여부를 검사합니다.

## iOS 빌드

Windows PowerShell만으로 iOS 바이너리를 컴파일할 수는 없습니다. 이 작업은 원본과 같은 **Linux cctools 교차 컴파일 환경**을 사용하도록 준비했습니다. 현재 PC에서 이 환경은 확인되지 않았습니다.

공개 소스 저장소: https://github.com/kkfromkor/edopro-ios-korean

`.github/workflows/ios-korean.yml`은 `ios-korean` 브랜치 업로드 또는 수동 실행으로 빌드합니다. 성공 시 검사 결과와 IPA를 공개 시험 릴리스에 올립니다. `ios-korean-11` 릴리스까지 전체 과정이 성공했습니다.

1. 원본의 cctools iOS 툴체인과 ARM64 vcpkg 의존성 설치
2. `bash porting/ios/build.sh` 실행: 정적 듀얼 엔진/Lua를 포함한 `ygopro` 타깃 빌드
3. `package_app.py`로 앱, 한국어 리소스, Info.plist 조립
4. ad hoc 서명 후 `EDOPro-Korean-arm64.ipa`를 Actions 아티팩트로 생성

Linux 환경을 직접 준비한 경우 같은 `build.sh`를 사용할 수 있습니다. 기본 경로는 `/opt/cctools`, `./vcpkg2`, `./premake5`이며 설치 명령은 워크플로에 있습니다. vcpkg 의존성은 `20261115` 릴리스에 고정했습니다. cctools는 원본의 `osxcross` 릴리스 배포물을 사용합니다.

ad hoc 서명은 일반 아이폰 설치용 개발자 서명이 아닙니다. 기기 설치에는 별도 사이드로딩/개발자 재서명이 필요합니다. 서명 인증서와 계정 정보는 이 저장소에 넣지 않습니다.

## 초기 iOS 변경

`gframe/iOS/porting_ios.mm`에서 앱 안의 `EDOProResources`를 Documents 폴더에 복사한 후 시작하도록 연결했습니다. 설정·덱 등 기존 사용자 파일은 보존합니다. 기본 덱은 최초 설치 때만 복사하며 삭제한 덱을 재생성하지 않습니다. `ios_korean_patch.mm`은 번들 패치 버전이 바뀔 때 명세에 있는 번역 파일만 갱신하고, 정규·델타 언어 저장소를 설정에 병합합니다. 사용자 DB·추가 설정·자동 갱신 선호는 유지하며, 같은 패치로 재실행하면 번역을 다시 덮어쓰지 않습니다. 이전 명세에 있던 폐기된 패치 파일만 제거합니다. 나머지 번들 리소스 자체의 업그레이드 정책은 후속 작업입니다.

## 기본 덱 삭제 대응

LiveContainer에서 기본 덱 삭제 확인 후에도 목록에 남는다는 보고에 대응했습니다. 기존 코드는 POSIX 삭제 실패를 화면에 알리지 않았습니다. iOS에서는 `ios_deck_storage.mm`의 Foundation 파일 API를 사용하고, 권한 오류가 발생하면 선택한 덱 파일과 덱 디렉터리의 잠금·쓰기 속성을 복구한 후 다시 삭제합니다. 실패 사유는 화면과 로그에 남기며 마지막 덱 삭제 후 편집 화면도 비웁니다. 이 대응은 보고된 기기의 원인을 확정한 것은 아닙니다.

별도로 확인한 기본 덱 자동 복구 문제도 수정했습니다. Documents의 `.edopro-decks-initialized`에 초기화 완료를 기록하고, 마커가 없는 이전 버전도 기존 설정과 덱 폴더가 있으면 그 내용을 유지합니다. 사용자 편집 파일을 덮어쓰거나 지운 기본 덱을 다시 채우지 않습니다.

macOS 15의 실제 Foundation API 테스트에서 잠긴 복사본의 삭제, 한국어·특수문자 파일명, 재실행·업데이트 시 삭제 유지, 사용자 파일 보존, 삭제 실패 반환과 심볼릭 링크 처리를 검증했습니다. LiveContainer 기기에서의 재확인은 필요합니다.

## 터치와 화면 배율 수정

네이티브 Irrlicht iOS 드라이버는 `UIScreen.scale`로 터치 좌표를 만들지만 렌더링에는 `nativeScale`을 사용합니다. 두 값이 다르거나 뷰 크기가 달라지는 경우 터치가 어긋납니다. `porting_ios.mm`에서 단일 터치를 UIKit 좌표로 되돌린 뒤 실제 뷰 영역과 드라이버 화면 크기로 변환하여, 마우스 이벤트 생성 전에 한 번만 전달합니다. 두 손가락/세 손가락 제스처와 SDL 드라이버는 기존 흐름을 유지합니다. 참고: [Irrlicht iOS 드라이버](https://github.com/edo9300/irrlicht1-8-4/blob/1.9-custom/source/Irrlicht/CIrrDeviceiOS.mm).

화면 배율은 `dpi_scale = 2`(200%)입니다. `ios_layout_version`이 없는 기존 설정도 최초 실행에 한 번 전환합니다. 이 버전 값은 앱의 백그라운드 전환이나 정상 종료 시 다른 설정과 함께 저장되므로 이후 사용자가 바꾼 배율은 유지됩니다. 터치 좌표에는 UI 배율을 중복 적용하지 않습니다.

CI에서 실제 C++ 좌표 변환 함수를 일반 Retina, Plus, 화면 확대, 가로 뷰 크기 변화, 경계와 화면 밖 드래그 좌표로 검사합니다. 실제 기기의 수정 후 터치 확인은 별도로 필요합니다.

## 아직 검증할 항목

- 기기 설치를 위한 IPA 재서명과 실제 기기 실행
- 첫 실행 복사 시간, 한글 입력·글꼴·터치·가로 화면·안전 영역
- 카드 이미지의 기기 내 다운로드/캐시: 공식 데스크톱 클라이언트의 공개 이미지 주소를 적용했고 샘플 JPEG 응답을 확인함
- 온라인 방 목록/대전, 로컬 네트워크 권한, 덱 편집, 리플레이
- 최신 엔진과 배포본의 카드 데이터/스크립트 조합 및 자동 업데이트
- iOS용 WindBot은 포함하지 않았으므로 AI 대전 지원 여부는 별도로 검토

검증 명령:

```powershell
python -m unittest discover -s porting/ios/tests -v
git diff --check
```
