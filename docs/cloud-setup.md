# クラウド（Linux）での確かめ方

Linux のクラウドセッションで `bash scripts/check.sh` を通すための設定と、Android SDK の入れ方。
判断の理由は [adr/T013_cloud-check.md](adr/T013_cloud-check.md) にある。

## 前提
- Linux のクラウドセッションで作業する（macOS は考えない）
- Java 21 が `PATH` にある（今のクラウドでは `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64` が設定済み）
- PowerShell はない。`scripts\check.ps1` の代わりに `bash scripts/check.sh` を使う（AGENTS.md「コマンド」）
- コンテナはセッションごとに作り直される。SDK・Gradle・Robolectric の取得は毎回起きる

## ネットワークの許可
| 宛先 | 使い道 | 許可 |
|---|---|---|
| `dl.google.com` | cmdline-tools・SDK の部品・Google の Maven（`dl.google.com/dl/android/maven2`） | 開発者が足した |
| `services.gradle.org` | Gradle の本体 | もとから届く |
| `repo.maven.apache.org`・`repo1.maven.org`（Maven Central） | 依存・Robolectric の android-all | もとから届く |
| `plugins.gradle.org` | Gradle のプラグイン | もとから届く |

- 許可の追加は開発者が行う。AI は足りない宛先を報告する（`docs/security.md`）

## セットアップスクリプト
クラウド環境の設定の「セットアップスクリプト」に、次の3行を貼る。設定するのは開発者。

```bash
if [ -f MemoApp/scripts/setup-android-sdk.sh ]; then
  bash MemoApp/scripts/setup-android-sdk.sh || echo "警告：Android SDK を入れられませんでした（docs/cloud-setup.md）" >&2
fi
```

- セットアップスクリプトは、リポジトリの clone の後、Claude が始まる前に root で動く
- 作業ディレクトリはリポジトリの親で、リポジトリは相対パス `MemoApp/` にある
- `if [ -f ... ]` で囲むのは、スクリプトがないブランチやセッションで失敗しないようにするため
- SDK の導入が失敗しても、セットアップは止めない（止めるとセッションが始まらないため）。失敗は警告と `check.sh` の結果で分かる
- `ANDROID_HOME` は渡さない。`setup-android-sdk.sh` の既定と `check.sh` の候補が、どちらも `/opt/android-sdk` でそろう

## `setup-android-sdk.sh` が入れるもの
| もの | 値 |
|---|---|
| 入れる場所 | `ANDROID_HOME`。未設定なら `/opt/android-sdk` |
| cmdline-tools | `commandlinetools-linux-16111833_latest.zip`（`dl.google.com`）。SHA-256 を照合してから展開する |
| SDK の部品 | `build-tools;36.0.0`・`platforms;android-37.0` |

- 部品は `android sdk install` で入れる（`sdkmanager` は非推奨なので使わない）
- `platform-tools` は入れない。AGP が `gradlew check` の中で自動で入れる（ライセンスのファイルがあるため）
- 何度実行してもよい。入っているものは飛ばす
- Android CLI の利用状況のデータは送らない（`--no-metrics` を付ける）

### `android` の本体
- zip の `cmdline-tools/latest/bin/android` は約5MBの起動役である
- `~/.android/bin/android-cli` がなければ、`https://dl.google.com/android/cli/latest/android-cli`（約79MB）を取得して実行する（コンテナはセッションごとに作り直されるので、実際にはセッションごとに1回取得する）
- 本体はハッシュで照合しておらず、版も「latest」で変わる（2026-12-03 は起動役 1.0.15498356、本体 1.1.16919734）
- `~/.android/` の下に `analytics.settings`・`cli/tos_displayed`・`cli/last_update_check` もできる
- この扱いは開発者が受け入れた（2026-12-03。理由は ADR の「結果」）

### ライセンス
- `android sdk install` で入れると、`licenses/android-sdk-license` ができる
- 新しい cmdline-tools の `sdkmanager --licenses` は「不要」と出るだけで、このファイルを作らない
- このファイルがないと、AGP は足りない部品を自動で入れられない
- ライセンスへの同意は、T013 の計画の承認で開発者が行った

### AGP を上げたとき
- 必要な build-tools・platform の版が変わることがある
- `scripts/setup-android-sdk.sh` の先頭の `SDK_PACKAGES` を直す。この節の表と ADR も直す
- cmdline-tools の版を上げるときは、同じく先頭の `CMDLINE_TOOLS_URL` と `CMDLINE_TOOLS_SHA256` を直す

## 手で入れるとき
- root で `bash scripts/setup-android-sdk.sh` を実行する（`/opt/android-sdk` は root でないと書けない）
- AI がクラウドのコンテナで実行するのに、承認は要らない（`docs/security.md`）

## 確かめ方
- `bash scripts/check.sh` が通ること（終了コード 0）
- 最初の2行に、使う Java と SDK の場所が出る（標準エラー出力）

| 終了コード | 意味 |
|---|---|
| 0 | `gradlew check` が成功した |
| Gradle の終了コード（ふつうは 1） | ビルド・lint・テストのどれかが失敗した |
| 2 | Java 21 か Android SDK が見つからず、Gradle を呼ばなかった |

## よくある失敗
| 症状 | 原因 | 対処 |
|---|---|---|
| `$'\r'` のエラー | 改行コードが CRLF | T012 の `.gitattributes` を確かめる |
| `check.sh` の終了コード 2 | Java 21 か SDK がない | セットアップスクリプトの設定を確かめる |
| ライセンス未同意で AGP が部品を取れない | `licenses/` がない | `setup-android-sdk.sh` を流し直す |
| セットアップの警告「Android SDK を入れられませんでした」の後、Gradle が SDK のエラーで失敗する | SDK の導入が途中で止まった | root で `setup-android-sdk.sh` を流し直す。`cmdline-tools/latest が不完全です` と出たら、そのフォルダを消してから流し直す（消すのは開発者の承認を得てから） |
| Maven Central が HTTP 429 | プロキシ経由の一時的な制限 | 数分おいて流し直す（AGENTS.md「失敗したときの扱い」） |
| 初回がとても遅い | SDK・Gradle・Robolectric をセッションごとに取り直す | バックグラウンドで実行する |
