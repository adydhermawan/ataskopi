#!/usr/bin/env bash
# Builds the cashier APK and publishes it as a GitHub release. Phones that have
# the app pick it up from there.
#
# Before running: raise "version:" in ataskopi_pos/pubspec.yaml, both parts
# (0.2.0+2 -> 0.2.1+3). Phones compare the number after "+".
set -euo pipefail

repo="adydhermawan/ataskopi"
api_url="https://ataskopi.dady.my.id"
cd "$(dirname "$0")/../ataskopi_pos"

# Without it the build is signed with this computer's debug key, which installed
# phones reject unless it happens to be the same key.
[[ -f android/key.properties ]] || { echo "android/key.properties belum ada" >&2; exit 1; }

version=$(sed -n 's/^version: *//p' pubspec.yaml)
name=${version%+*}
code=${version#*+}
[[ "$version" == *+* && "$code" =~ ^[0-9]+$ ]] || { echo "version harus berbentuk x.y.z+n" >&2; exit 1; }
tag="pos-v$name"

published=$(curl -fsSL "https://github.com/$repo/releases/latest/download/version.json" 2>/dev/null |
  sed -n 's/.*"versionCode": *\([0-9]*\).*/\1/p' || true)
if [[ -n "$published" && "$code" -le "$published" ]]; then
  echo "versionCode $code harus lebih besar dari yang sudah rilis ($published)" >&2
  exit 1
fi

flutter build apk --release --dart-define=API_BASE_URL="$api_url"

out=build/release
mkdir -p "$out"
cp build/app/outputs/flutter-apk/app-release.apk "$out/kasir-ataskopi.apk"
printf '{"versionCode": %s, "versionName": "%s", "apkUrl": "%s"}\n' \
  "$code" "$name" "https://github.com/$repo/releases/download/$tag/kasir-ataskopi.apk" > "$out/version.json"

gh release create "$tag" "$out/kasir-ataskopi.apk" "$out/version.json" \
  --repo "$repo" --target "$(git rev-parse HEAD)" --latest \
  --title "Kasir AtasKopi $name" --notes "Build $code"
