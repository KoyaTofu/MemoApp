#!/usr/bin/env bash
# クラウド（Linux）に Android SDK を入れる（docs/cloud-setup.md）
# 使い方: bash scripts/setup-android-sdk.sh（/opt/android-sdk に入れるときは root で実行する）
#
# - 入れる場所は ANDROID_HOME。未設定なら /opt/android-sdk（scripts/check.sh の候補と同じ）
# - cmdline-tools を取得して SHA-256 を照合し、下の SDK_PACKAGES を入れる
# - platform-tools は入れない。AGP が gradlew check の中で自動で入れる
# - 何度実行してもよい。入っているものは飛ばす
set -euo pipefail

# 版を変えるときはここを直す（docs/cloud-setup.md・docs/adr/T013_cloud-check.md）
CMDLINE_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-16111833_latest.zip"
CMDLINE_TOOLS_SHA256="0877a1d048fe4a24efe2eff536ca4223f7adeb58648bb81909d33c446918cfa8"
SDK_PACKAGES=("build-tools;36.0.0" "platforms;android-37.0")

err() {
    printf '%s\n' "$*" >&2
}

for cmd in curl unzip sha256sum; do
    if ! command -v "$cmd" > /dev/null 2>&1; then
        err "必要なコマンドがありません：$cmd"
        exit 2
    fi
done

sdk="${ANDROID_HOME:-}"
if [ -z "$sdk" ]; then
    sdk=/opt/android-sdk
fi
latest="$sdk/cmdline-tools/latest"
android_cmd="$latest/bin/android"

# 一時ディレクトリは、失敗したときも消す。消すのはこのスクリプトが作ったものだけ
tmp_dir=""
cleanup() {
    if [ -n "$tmp_dir" ]; then
        rm -rf -- "$tmp_dir"
        tmp_dir=""
    fi
}
trap cleanup EXIT

# --- 手順 1・2：cmdline-tools ---
if [ -f "$android_cmd" ]; then
    echo "cmdline-tools は入っています：$latest"
elif [ -e "$latest" ]; then
    # 途中で止まった残り。削除は元に戻しにくいので、スクリプトでは消さない
    err "cmdline-tools/latest が不完全です。消してから流し直してください：$latest"
    exit 1
else
    # 移す先と同じファイルシステムに一時ディレクトリを作り、mv を名前の変更だけで済ませる
    mkdir -p "$sdk/cmdline-tools"
    tmp_dir="$(mktemp -d -p "$sdk/cmdline-tools")"
    zip="$tmp_dir/cmdline-tools.zip"
    echo "cmdline-tools を取得します：$CMDLINE_TOOLS_URL"
    curl --fail --silent --show-error --location --output "$zip" "$CMDLINE_TOOLS_URL"
    if ! printf '%s  %s\n' "$CMDLINE_TOOLS_SHA256" "$zip" | sha256sum -c --status -; then
        err "cmdline-tools の SHA-256 が合いません。取得したファイルを使わずに止めます：$CMDLINE_TOOLS_URL"
        exit 1
    fi
    unzip -q "$zip" -d "$tmp_dir"
    mv "$tmp_dir/cmdline-tools" "$latest"
    cleanup
    echo "cmdline-tools を入れました：$latest"
fi

# --- 手順 3：SDK の部品 ---
# package.xml は部品の導入の最後にできる。途中で止まったフォルダを、入っていると誤って飛ばさないために使う
need_install=false
for pkg in "${SDK_PACKAGES[@]}"; do
    if [ ! -f "$sdk/${pkg//;//}/package.xml" ]; then
        need_install=true
    fi
done
if [ "$need_install" = true ]; then
    echo "SDK の部品を入れます：${SDK_PACKAGES[*]}"
    # --no-metrics：Android CLI が既定で送る利用状況のデータを送らない
    "$android_cmd" --no-metrics --sdk="$sdk" sdk install "${SDK_PACKAGES[@]}"
else
    echo "SDK の部品は入っています：${SDK_PACKAGES[*]}"
fi
