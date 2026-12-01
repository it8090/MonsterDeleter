#!/bin/bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
root="$PWD"
dist="$root/dist"
name=MonsterDeleter
mode="${1:-run}"
plist="$root/Support/Info.plist"
mkdir -p "$dist"

case "$mode" in
    --release)
        build_args=(-c release --arch arm64 --arch x86_64)
        bundle_dir="$dist/release"
        ;;
    run|--debug|--logs|--telemetry|--verify)
        build_args=(-c debug)
        bundle_dir="$dist"
        ;;
    *)
        printf '用法 %s [--verify|--debug|--logs|--telemetry|--release]\n' "$0" >&2
        exit 2
        ;;
esac

bundle="$bundle_dir/$name.app"
executable="$bundle/Contents/MacOS/$name"

if [[ "$mode" != --release ]]; then
    while read -r pid path; do
        if [[ "$path" == "$executable" ]]; then kill "$pid" 2>/dev/null || true; fi
    done < <(/bin/ps -axo pid=,comm=)
fi

swift build "${build_args[@]}" --product "$name"
build_dir="$(swift build "${build_args[@]}" --show-bin-path)"
if [[ "$mode" == --release ]]; then
    architectures="$(xcrun lipo -archs "$build_dir/$name")"
    for architecture in arm64 x86_64; do
        if [[ " $architectures " != *" $architecture "* ]]; then
            printf '通用应用缺少 %s 架构\n' "$architecture" >&2
            exit 1
        fi
    done
fi

staging="$(mktemp -d "$dist/staging.XXXXXXXX")"
trap 'rm -rf "$staging"' EXIT
staged_bundle="$staging/$name.app"
mkdir -p "$staged_bundle/Contents/MacOS" "$staged_bundle/Contents/Resources" "$bundle_dir"
install -m 755 "$build_dir/$name" "$staged_bundle/Contents/MacOS/$name"
install -m 644 "$plist" "$staged_bundle/Contents/Info.plist"
install -m 644 "$root/Support/MonsterIcon.icns" "$staged_bundle/Contents/Resources/MonsterIcon.icns"
/usr/bin/ditto "$root/Support/Media" "$staged_bundle/Contents/Resources/Media"
/usr/bin/plutil -lint "$staged_bundle/Contents/Info.plist"
/usr/bin/codesign --force --sign - "$staged_bundle"
/usr/bin/codesign --verify --strict "$staged_bundle"
rm -rf "$bundle"
mv "$staged_bundle" "$bundle"

case "$mode" in
    --release)
        version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")"
        image="$name-$version-universal.dmg"
        /usr/bin/ditto "$bundle" "$staged_bundle"
        ln -s /Applications "$staging/Applications"
        /usr/bin/hdiutil create -quiet -ov -format UDZO -fs HFS+ -volname "$name" \
            -srcfolder "$staging" "$bundle_dir/$image"
        /usr/bin/hdiutil verify -quiet "$bundle_dir/$image"
        (cd "$bundle_dir" && /usr/bin/shasum -a 256 "$image" > "$image.sha256")
        printf '%s\n' "$bundle_dir/$image" "$bundle_dir/$image.sha256"
        ;;
    --debug)
        /usr/bin/open -na "$bundle"
        exec lldb --attach-name "$name" --wait-for
        ;;
    --logs|--telemetry)
        /usr/bin/open -na "$bundle"
        exec /usr/bin/log stream --info --style compact --predicate "processImagePath == '$executable'"
        ;;
    --verify)
        /usr/bin/open -na "$bundle"
        for attempt in {1..20}; do
            if /bin/ps -axo comm= | /usr/bin/grep -Fx "$executable" >/dev/null; then
                printf '已启动 %s\n' "$bundle"
                exit 0
            fi
            sleep 0.5
        done
        printf '应用启动失败 %s\n' "$bundle" >&2
        exit 1
        ;;
    run)
        /usr/bin/open -na "$bundle"
        ;;
esac
