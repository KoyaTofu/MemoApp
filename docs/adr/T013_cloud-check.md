# ADR T013_cloud-check: クラウド（Linux）での確かめ方と SDK の入れ方

- 状態：承認済み
- 日付：2026-12-03

## 背景
- 確かめるコマンドは `scripts\check.ps1` だけで、Windows の PowerShell が前提だった
- 開発は Linux のクラウドセッションでも行う。そこには PowerShell も Android SDK もない
- クラウドのコンテナはセッションごとに作り直される。SDK は毎回入れる必要がある
- ネットワークは許可された宛先にしか届かない。`dl.google.com` は開発者が許可を足した
- AGP は足りない SDK の部品を自分で入れようとするが、ライセンスが未同意のため失敗した
- 新しい cmdline-tools の `sdkmanager --licenses` は「不要」と出るだけで、ライセンスのファイルを作らない

## 決定
- Linux 用に `scripts/check.sh` を別に作る。中身は `check.ps1` と同じく「Java 21 と `ANDROID_HOME` を決めて `gradlew check` を呼ぶ」だけにする
- SDK を入れる処理は `check.sh` に入れず、`scripts/setup-android-sdk.sh` に分ける
  - `check.sh` は何度も実行する。SDK の取得は通信と root 権限が要り、セッションの最初に1回で足りる
- `setup-android-sdk.sh` は、クラウド環境のセットアップスクリプトから呼ぶ（下の案 C）
- SDK の部品は `android sdk install` で明示して入れる（`build-tools;36.0.0`・`platforms;android-37.0`）
  - こうすると `licenses/android-sdk-license` ができ、AGP が足りない部品（`platform-tools` など）を自分で入れられる
  - 2つを明示するのは、取得をセットアップの時に済ませ、取得の失敗をビルドの失敗と分けるため
  - `platform-tools` は明示しない。AGP が求める版に任せ、スクリプトで版を追いかけないため
- cmdline-tools は SHA-256 を照合してから展開する。合わなければ止める
- `check.sh` は、Java 21 か SDK が見つからないとき、Gradle を呼ばずに終了コード 2 で終わる
  - AGENTS.md「失敗したときの扱い」で、環境の問題はビルドの失敗と分けて扱うため
  - `check.ps1` は環境の問題でも終了コード 1（`throw`）のまま変えない。そろえるなら別のタスクにする

## 検討した他の案
SDK をセッションごとに入れる方法は、次の3つを比べた。

| 案 | 良い点 | 選ばなかった理由 |
|---|---|---|
| A：セットアップスクリプトに、SDK を入れる処理を全部書く | リポジトリを変えない。Claude の起動前に root で終わる | 中身が git に残らず、PR でレビューできない。AI からも見えない |
| B：`.claude/settings.json` の SessionStart フックから入れる | git に残る。環境の設定を変えなくてよい | PC のセッションでも動くので、クラウドかの判定が要る。再開のたびに動きうる。Claude 以外の AI には効かない |
| C（選んだ）：処理は `scripts/setup-android-sdk.sh` に書き、セットアップスクリプトはそれを呼ぶ3行だけにする | 処理が git に残り、レビューできる。PC には影響しない。ほかの AI や手でも使える | 開発者が環境の設定に3行を貼る必要がある（我慢する） |

ほかに比べたこと。

| 案 | 良い点 | 選ばなかった理由 |
|---|---|---|
| `check.ps1` を PowerShell 7（`pwsh`）で Linux でも動かす | スクリプトが1つで済む | クラウドに `pwsh` がない。入れるのは道具の追加になる |
| `check.sh` の中で SDK も入れる | 1つのコマンドで済む | 毎回通信と root 権限が要る。取得の失敗とビルドの失敗が混ざる |
| AGP の自動ダウンロードに任せる | スクリプトが要らない | ライセンスのファイルがないと失敗する |
| `sdkmanager --licenses` でライセンスに同意する | 昔からの手順 | 新しい cmdline-tools ではファイルを作らない。`sdkmanager` は非推奨 |

## 結果
- 良くなること
  - クラウドでも `bash scripts/check.sh` で、PC と同じ確認ができる
  - SDK の入れ方が git に残り、レビューできる
  - 環境の問題（終了コード 2）と、ビルドの失敗を見分けられる
- 我慢すること
  - セッションごとに SDK・Gradle・Robolectric を取り直すので、最初の `check.sh` が遅い
  - クラウド環境の設定（セットアップスクリプト・ネットワークの許可）は、開発者が手で行う
  - `android` の本体は、ハッシュで照合していない最新版を取得して実行する（2026-12-03 開発者が受け入れ）
    - zip の `cmdline-tools/latest/bin/android` は約5MBの起動役である
    - `~/.android/bin/android-cli` がなければ、`https://dl.google.com/android/cli/latest/android-cli`（約79MB）を取得して実行する（コンテナはセッションごとに作り直されるので、実際にはセッションごとに1回取得する）
    - 本体はハッシュで照合しておらず、版も「latest」で変わる（今回は起動役 1.0.15498356、本体 1.1.16919734）
    - `~/.android/` の下に `analytics.settings`・`cli/tos_displayed`・`cli/last_update_check` もできる
- 今後気をつけること
  - AGP を上げて build-tools・platform の版が変わったら、`setup-android-sdk.sh` の `SDK_PACKAGES` と `docs/cloud-setup.md` を直す
  - 直し忘れても、ライセンスのファイルがあれば AGP が自動で入れるので、ビルドは通る見込み。ただし `check.sh` の初回が遅くなる
  - Maven Central はプロキシ経由で一時的に 429 を返すことがある。環境の問題として扱う
  - Android CLI は既定で利用状況のデータを送る。`setup-android-sdk.sh` では `--no-metrics` を付けて送らない
  - `--no-metrics` は `android --help` に出ない隠しオプションである。なくなったら外す
