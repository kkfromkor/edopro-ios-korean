# EDOPro 한국어 iOS 시험판

[IPA 다운로드 · 약 135 MB](https://github.com/kkfromkor/edopro-ios-korean/releases/download/ios-korean-7/EDOPro-Korean-arm64.ipa) · [릴리스와 검증 결과](https://github.com/kkfromkor/edopro-ios-korean/releases/tag/ios-korean-7) · [포팅 작업 안내](porting/ios/README.md)

한국어 카드 DB·메뉴·폰트와 공식 이미지 다운로드 설정을 포함한 비공식 ARM64 포트입니다. build 7은 LiveContainer에서 보고된 기본 덱 삭제 문제에 대응하여 iOS 삭제 처리를 보강하고, 지운 기본 덱의 자동 복구를 막습니다. 터치 좌표 보정과 화면 스케일링 200%도 유지합니다. Apple 파일 처리·컴파일·좌표 계산·패키징·리소스 검사를 통과했으며 LiveContainer 실기기 확인은 별도로 필요합니다. 일반 사이드로딩 설치에는 재서명이 필요합니다.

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
