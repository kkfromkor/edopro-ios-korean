#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
python3 porting/ios/tests/prepare_runtime_fixture.py
mkdir -p build/ios-korean/runtime-test/build8
# Pin the public failing build. Compile its real loader against the same test
# so the regression is demonstrated before validating the replacement.
git fetch --no-tags --depth=1 https://github.com/kkfromkor/edopro-ios-korean.git 3552472d55cbd10afade03b678ada46a33b404af
for file in data_manager.cpp data_manager.h; do
    git show "3552472d55cbd10afade03b678ada46a33b404af:gframe/$file" > "build/ios-korean/runtime-test/build8/$file"
done
for source in build/ios-korean/runtime-test/build8 gframe; do
    g++ -std=c++17 -O1 -ffunction-sections -fdata-sections \
        -I"$source" -Igframe -I/usr/include/irrlicht \
        "$source/data_manager.cpp" gframe/ireadfile_sqlite.cpp \
        porting/ios/tests/data_manager_locale_test.cpp \
        -Wl,--gc-sections -lsqlite3 -lfmt -lIrrlicht -o build/ios-korean/runtime-test/loader-test
    if [[ "$source" == gframe ]]; then
        build/ios-korean/runtime-test/loader-test build/ios-korean/EDOProResources build/ios-korean/runtime-test
    else
        build/ios-korean/runtime-test/loader-test build/ios-korean/EDOProResources build/ios-korean/runtime-test --expect-build8-regression
    fi
done
