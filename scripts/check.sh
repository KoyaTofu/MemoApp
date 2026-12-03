#!/usr/bin/env bash
# Android lint・ktlint・単体テストをまとめて実行する（AGENTS.md「コマンド」）
# 使い方: bash scripts/check.sh [追加の Gradle 引数]
#
# - Robolectric（SDK 36）は Java 21 が必要。JAVA_HOME → PATH の java → /usr/lib/jvm の順に Java 21 以上を探す
# - ANDROID_HOME → ANDROID_SDK_ROOT → /opt/android-sdk → $HOME/Android/Sdk の順に SDK を探す
# - Java か SDK が見つからないときは、Gradle を呼ばずに終了コード 2 で終わる
# - SDK の入れ方は docs/cloud-setup.md
set -euo pipefail

err() {
    printf '%s\n' "$*" >&2
}

# JDK のフォルダの release から JAVA_VERSION の主版（先頭の数）を出す。読めなければ何も出さない
# release の改行が CRLF でも同じ結果にするため、\r を取ってから読む。最後の行に改行がなくても読む
java_major() {
    local release="$1/release" line
    [ -f "$release" ] || return 0
    while IFS= read -r line || [ -n "$line" ]; do
        if [[ "$line" =~ ^JAVA_VERSION=\"([0-9]+) ]]; then
            printf '%s' "${BASH_REMATCH[1]}"
            return 0
        fi
    done < <(tr -d '\r' < "$release")
}

# JDK のフォルダが Java 21 以上なら成功を返す
is_java21_or_later() {
    local major
    major="$(java_major "$1")"
    [ -n "$major" ] && [ "$major" -ge 21 ]
}

# 候補 3：/usr/lib/jvm の中から選ぶ。主版が 21 のものを優先し、なければ 21 以上で一番古いもの
find_java_in_jvm_dir() {
    local dir real major best="" best_major=""
    for dir in /usr/lib/jvm/*/; do
        [ -d "$dir" ] || continue
        real="$(readlink -f "$dir")"
        major="$(java_major "$real")"
        [ -n "$major" ] && [ "$major" -ge 21 ] || continue
        if [ "$major" -eq 21 ]; then
            printf '%s' "$real"
            return 0
        fi
        if [ -z "$best_major" ] || [ "$major" -lt "$best_major" ]; then
            best="$real"
            best_major="$major"
        fi
    done
    printf '%s' "$best"
}

# --- Java 21 を決める ---
java_home=""
if [ -n "${JAVA_HOME:-}" ] && is_java21_or_later "$JAVA_HOME"; then
    java_home="$JAVA_HOME"
fi
if [ -z "$java_home" ] && command -v java > /dev/null 2>&1; then
    candidate="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"
    if is_java21_or_later "$candidate"; then
        java_home="$candidate"
    fi
fi
if [ -z "$java_home" ]; then
    java_home="$(find_java_in_jvm_dir)"
fi
if [ -z "$java_home" ]; then
    err "Java 21 以上が見つかりません。JAVA_HOME に Java 21 以上を設定してください（docs/cloud-setup.md）"
    exit 2
fi
# 相対パスでも、下でリポジトリのルートに移った後に使えるよう、絶対パスに直す
java_home="$(CDPATH= cd -- "$java_home" && pwd -P)"
export JAVA_HOME="$java_home"

# --- ANDROID_HOME を決める ---
# 環境変数で明示されたフォルダがないときは、設定の誤りを隠さないよう、ほかの候補に進まない
android_home=""
if [ -n "${ANDROID_HOME:-}" ]; then
    if [ ! -d "$ANDROID_HOME" ]; then
        err "ANDROID_HOME に設定されたフォルダがありません：$ANDROID_HOME"
        exit 2
    fi
    android_home="$ANDROID_HOME"
elif [ -n "${ANDROID_SDK_ROOT:-}" ]; then
    if [ ! -d "$ANDROID_SDK_ROOT" ]; then
        err "ANDROID_SDK_ROOT に設定されたフォルダがありません：$ANDROID_SDK_ROOT"
        exit 2
    fi
    android_home="$ANDROID_SDK_ROOT"
elif [ -d /opt/android-sdk ]; then
    android_home=/opt/android-sdk
elif [ -n "${HOME:-}" ] && [ -d "$HOME/Android/Sdk" ]; then
    android_home="$HOME/Android/Sdk"
else
    err "Android SDK が見つかりません。ANDROID_HOME を設定するか、docs/cloud-setup.md の手順で入れてください"
    exit 2
fi
android_home="$(CDPATH= cd -- "$android_home" && pwd -P)"
export ANDROID_HOME="$android_home"

err "使う Java（JAVA_HOME）：$JAVA_HOME"
err "使う Android SDK（ANDROID_HOME）：$ANDROID_HOME"

# リポジトリのルート（このスクリプトの1つ上）に移ってから Gradle を呼ぶ
cd "$(dirname "${BASH_SOURCE[0]}")/.."
# sh で呼ぶのは、gradlew に実行権限がなくても動かすため。exec で Gradle の終了コードをそのまま返す
exec sh ./gradlew check "$@"
