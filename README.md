# EDOPro 한국어 iOS 시험판

[IPA 다운로드 · 약 135 MB](https://github.com/kkfromkor/edopro-ios-korean/releases/download/ios-korean-11/EDOPro-Korean-arm64.ipa) · [릴리스와 검증 결과](https://github.com/kkfromkor/edopro-ios-korean/releases/tag/ios-korean-11) · [포팅 작업 안내](porting/ios/README.md)

한국어 카드 DB·메뉴·폰트와 공식 이미지 다운로드 설정을 포함한 비공식 ARM64 포트입니다. build 11은 번역 DB가 있어도 카드 이름·효과가 영어로 남을 수 있는 연결 오류를 수정합니다. build 8의 실제 로더에서 언어 재적용 후 지연 도착한 카드 DB의 영어 표시를 재현했고, 수정된 로더는 같은 조건에서 한국어 63,030개 항목 조회를 통과했습니다. 정규 6개 + 델타 20개 DB, 터치 보정, 화면 배율 200%, 기본 덱 삭제 수정도 유지합니다. 보고된 LiveContainer 신규 설치 기기에서의 최종 확인은 아직 필요합니다. 원본 패치에 아직 없는 번역은 포함되지 않습니다. 일반 사이드로딩 설치에는 재서명이 필요합니다.

# [Project Ignis](https://github.com/ProjectIgnis): EDOPro

The bleeding-edge automatic duel simulator, a fork of the [YGOPro client](https://github.com/Fluorohydride/ygopro).

All YGOPro forks and known automatic duel simulators are powered by the [YGOPro core (ocgcore)](https://github.com/Fluorohydride/ygopro-core), an automated scripting engine for the Yu-Gi-Oh! Official Card Game. EDOPro is powered by our own [ocgcore fork](https://github.com/edo9300/ygopro-core).

Due to many accumulated changes in this client and its core, it is incompatible with simulators not derived from this fork.

This repository is for the game client only. Related Ignis projects:
- [Canonical card script collection](https://github.com/ProjectIgnis/CardScripts)
- [Canonical card databases collection](https://github.com/ProjectIgnis/BabelCdb)
- [WindBot Ignite](https://github.com/ProjectIgnis/windbot/)

## Contributing

Please keep all usage questions and Windows and macOS bug reports on Discord; do not open an issue or pull request for this purpose.
We are not taking suggestions or feature requests and the issue tracker is not to be used for this purpose either.

Otherwise, pull requests are welcome! It might take some time for them to be evaluated since we are pretty swamped with a lot work to be done.

Check out the [wiki](https://github.com/edo9300/edopro/wiki/) for possibly outdated build instructions and a partial user manual.

## Project Ignis

We are an international, open-source collaboration staffed entirely by volunteers and we welcome support on our projects.
Reach out to us on Discord to learn how to contribute and join!

_Ignis_ is the fire and light of knowledge passed from the gods to humanity in Greco-Roman mythology.
This represents our vision for all of our projects and work and recognizes the contribution of every individual on the team.

[Debut announcement on Reddit](https://www.reddit.com/r/yugioh/comments/fvdn7v/presenting_project_ignis_edopro_the_opensource/).

## License

EDOPro is free/libre and open source software licensed under the GNU Affero General Public License, version 3 or later.
Dependencies and resources may be provided under different licenses.
Please see [LICENSE](https://github.com/edo9300/edopro/blob/master/LICENSE) and [COPYING](https://github.com/edo9300/edopro/blob/master/COPYING) for more details.

Yu-Gi-Oh! is a trademark of Shueisha and Konami. This project is not affiliated with or endorsed by Shueisha or Konami.
