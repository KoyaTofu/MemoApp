# 実装計画 T013：クラウド（Linux）での検証

- 対象の仕様：`docs/spec.md` に該当なし（開発の土台のタスク。受け入れ条件 F番号はない）
- 対象のタスク：`docs/tasks.md` の T013
- 状態：承認済み
- 承認：2026-12-03（「確認したいこと」は、開発者が推奨案で決めた）

## 設計方針

### 全体
- Linux（クラウドを含む）で `scripts\check.ps1` と同じ確認をする `scripts/check.sh` を作る
- 中身は `check.ps1` と同じく「Java 21 と `ANDROID_HOME` を決めて `gradlew check` を呼ぶ」だけにする
- Android SDK を入れる処理は `check.sh` に入れない。別のスクリプト `scripts/setup-android-sdk.sh` に分ける
  - 理由：`check.sh` は何度も実行する。SDK の取得は通信と root 権限が要り、セッションの最初に1回で足りる
- SDK の入れ方と、クラウド環境の設定（ネットワークの許可・セットアップスクリプト）は `docs/cloud-setup.md` に書く
- 判断の理由は ADR `docs/adr/T013_cloud-check.md` に残す
- 対象は Linux だけにする。macOS は使わないので考えない

### 前提の順番
- T012（文字コードと改行の統一）が先にマージされている前提にする
  - `.gitattributes` で `*.sh` が LF になる。CRLF のままだと bash が `$'\r'` で失敗する
  - `gradlew` の実行権限も T012 で直る
- T002（ktlint）は T013 の後に入る。単体テストだけのコマンドが `-x lint -x ktlintCheck` に変わったら、T002 で `check.sh` の行も同じように直す
- T013 の作業ブランチは、T012 のマージ後の `main` から作る

### `scripts/check.sh` の仕様
`check.ps1` と同じ動きを bash で書く。

#### 使い方
- `bash scripts/check.sh [追加の Gradle 引数]`
- 先頭は `#!/usr/bin/env bash` と `set -euo pipefail`
- 先頭のコメントは `check.ps1` と同じく「lint と単体テストをまとめて実行する（AGENTS.md「コマンド」）」と使い方の1行にする（T002 はこのコメントを直す前提でいる）
- どのディレクトリから実行しても、スクリプトの1つ上（リポジトリのルート）に移ってから Gradle を呼ぶ
- 実行権限（`100755`）を `git update-index --chmod=+x` で付けてコミットする（T012 の計画の「T013 への引き継ぎ」）。ただし説明のコマンドは `bash scripts/check.sh` にし、実行権限に頼らない
- `*.sh` は T012 の `.gitattributes`（`eol=lf`）で LF になる。ほかのテキストは作業ツリーで CRLF になる

#### CRLF の作業ツリーで気をつけること（T012 の計画の「T013 への引き継ぎ」）
| 場面 | 扱い |
|---|---|
| リポジトリの CRLF のテキスト（`*.properties`・`*.toml` など）をシェルで読む | `check.sh`・`setup-android-sdk.sh` では読まない。読む必要が出たら、`tr -d '\r'` で `\r` を取ってから使う |
| `grep 'xxx$'` で行末を探す | 2つのスクリプトでは使わない。使うときは `grep -P 'xxx\r?$'` のように `\r` を許す（GNU grep の基本の正規表現では `\r` が CR にならず、`grep 'xxx\r\?$'` は CRLF の行に当たらない） |
| `$JAVA_HOME/release` を読む | JDK のファイルでリポジトリの外なので LF の見込み。ただし念のため `\r` を取ってから版を読む（どちらの改行でも同じ結果にするため） |

#### Java 21 の決め方（上から順に試し、最初に見つかったものを使う）
| 順 | 候補 | 確かめ方 |
|---|---|---|
| 1 | 環境変数 `JAVA_HOME` | `$JAVA_HOME/release` の `JAVA_VERSION` の先頭の数が 21 以上 |
| 2 | `PATH` 上の `java` | `readlink -f` で実体をたどり、2つ上のディレクトリを `JAVA_HOME` の候補にする。その `release` で 1 と同じく確かめる |
| 3 | `/usr/lib/jvm/*` | 各ディレクトリの `release` で確かめる。主版が 21 のものを優先し、なければ 21 以上で一番古いものを使う（新しすぎる Java（25 など）は、Gradle や AGP が対応していないおそれがあるため） |

- 見つかったら `JAVA_HOME` に入れて `export` する。変えるのはこのスクリプトの中だけで、シェルの設定ファイル（`~/.bashrc` など）は書き換えない
- 版の判定は `check.ps1` と同じく `release` ファイルで行う（`java -version` の出力の形に頼らない）
- 今のクラウドでは `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64`（OpenJDK 21.0.13.1）が設定済みで、候補 1 で決まる
- `JAVA_HOME` が空の文字列のときは、未設定と同じに扱う

#### `ANDROID_HOME` の決め方（上から順に試す）
| 順 | 候補 | 扱い |
|---|---|---|
| 1 | 環境変数 `ANDROID_HOME` | 設定されていればそれを使う。空の文字列は未設定と同じに扱う（`check.ps1` と同じ）。フォルダがなければ、ほかの候補に進まずエラーにする（明示した設定の誤りを隠さないため） |
| 2 | 環境変数 `ANDROID_SDK_ROOT` | 1 と同じ |
| 3 | `/opt/android-sdk` | フォルダがあれば使う（クラウドでの置き場所。`setup-android-sdk.sh` の既定） |
| 4 | `$HOME/Android/Sdk` | フォルダがあれば使う（Linux 版 Android Studio の既定の置き場所） |

- 見つかったら `ANDROID_HOME` に入れて `export` する。`local.properties` は作らない・書かない（`docs/security.md`）
- SDK の中身（platform 37 など）は確かめない。`check.ps1` も確かめていないため。足りないものは Gradle のエラーに任せる（クラウドでは `setup-android-sdk.sh` が入れる）

#### 見つからないときのメッセージ
標準エラー出力に日本語で出し、Gradle を呼ばずに終わる。

| 場面 | メッセージ |
|---|---|
| Java 21 以上がない | `Java 21 以上が見つかりません。JAVA_HOME に Java 21 以上を設定してください（docs/cloud-setup.md）` |
| `ANDROID_HOME`（または `ANDROID_SDK_ROOT`）のフォルダがない | `ANDROID_HOME に設定されたフォルダがありません：<値>` |
| SDK の候補がどれもない | `Android SDK が見つかりません。ANDROID_HOME を設定するか、docs/cloud-setup.md の手順で入れてください` |

- 見つかったときは、使う Java と SDK の場所を標準エラー出力に1行ずつ出す（環境の問題を調べやすくするため）

#### 引数の渡し方
- 受け取った引数を、そのまま `gradlew check` の後ろに渡す（`"$@"`）。`check.ps1` の `@args` と同じ
- 例：`bash scripts/check.sh -x lint` → `gradlew check -x lint`
- 呼び方は `exec sh ./gradlew check "$@"` にする
  - `sh` で呼ぶのは、`gradlew` の実行権限がない状態（T012 の前・ZIP での取得など）でも動かすため
  - `exec` にするのは、Gradle の終了コードをそのまま返すため

#### 終了コード
| コード | 意味 |
|---|---|
| 0 | `gradlew check` が成功した |
| Gradle の終了コード（ふつうは 1） | ビルド・lint・テストのどれかが失敗した |
| 2 | Java 21 か Android SDK が見つからず、Gradle を呼ばなかった |

- 環境の問題を 2 に分けるのは、AGENTS.md「失敗したときの扱い」で「環境の問題は直さずに報告する」と分けて扱うため
- Maven Central の一時的な 429（下の「ネットワークの一時的な失敗」）は Gradle の中で起きる。このため `check.sh` からは 2 にならず、Gradle の終了コードになる
- 429 かどうかは出力で見分ける。`check.sh` で出力を読んで再実行する処理は作らない（失敗を隠さないため）
- `check.ps1` は環境の問題でも `throw`（終了コード 1）になる。`check.ps1` はこのタスクでは変えない（確認したいこと 8）

#### ネットワークの一時的な失敗
- Maven Central（`repo.maven.apache.org`・`repo1.maven.org`）は、プロキシ経由で一時的に HTTP 429 を返すことがある
- Gradle の依存と、Robolectric の android-all の取得の両方で起きた。数分おいて流し直すと通った（進行役が確かめた）
- 扱い：環境の問題とする。出力に `429` があれば、数分おいて1回だけ流し直す。それでも失敗したら直さずに報告する
- この扱いは AGENTS.md「失敗したときの扱い」の「環境の問題」の例と、`docs/cloud-setup.md` の「よくある失敗」に書く

### `scripts/setup-android-sdk.sh` の仕様
クラウドのセッションごとに SDK を入れるスクリプト。クラウド環境のセットアップスクリプトから呼ぶ（案 C。次の節で比べる）。

- 入れる場所は `ANDROID_HOME`。未設定なら `/opt/android-sdk`
- どのディレクトリから実行しても動くようにする（セットアップスクリプトはリポジトリの親で動くため）

#### 手順
| 順 | すること | 飛ばす条件 |
|---|---|---|
| 1 | `$ANDROID_HOME/cmdline-tools/` を作り（`mkdir -p`）、その中に `mktemp -d -p "$ANDROID_HOME/cmdline-tools"` で新しい空の一時ディレクトリを作る。cmdline-tools（下の表）を `curl --fail` でそこに保存する。`sha256sum -c` で照合し、合わなければ止める | `$ANDROID_HOME/cmdline-tools/latest/bin/android` がある |
| 2 | 照合が通ってから、一時ディレクトリの中で `unzip` する。zip の直下にある `cmdline-tools/` を `$ANDROID_HOME/cmdline-tools/latest` に移す。終わったら一時ディレクトリを消す | 1 と同じ |
| 3 | `"$ANDROID_HOME/cmdline-tools/latest/bin/android" --sdk="$ANDROID_HOME" sdk install "build-tools;36.0.0" "platforms;android-37.0"` を実行する | `$ANDROID_HOME/build-tools/36.0.0/package.xml` と `$ANDROID_HOME/platforms/android-37.0/package.xml` が両方ある |

- 一時ディレクトリを `$ANDROID_HOME/cmdline-tools/` の中に作るのは、移す先と同じファイルシステムにして、`mv` を名前の変更だけで済ませるため（途中で止まっても半端な `latest` が残りにくい）
- 一時ディレクトリは `trap` で、失敗したときも消す。消すのはスクリプトが自分で作った一時ディレクトリだけにする
- zip の中は `cmdline-tools/bin/...` の形で、`cmdline-tools/` が直下にある（レビュー担当が zip を取得して確かめた）
- `$ANDROID_HOME/cmdline-tools/latest` があるのに `bin/android` がないときは、途中で止まった残りとみなす。上書きせず、メッセージ（`cmdline-tools/latest が不完全です。消してから流し直してください：<パス>`）を出して止める（終了コード 1）。消すのは削除の操作なので、スクリプトでは行わない
- 手順 3 の判定に `package.xml` を使うのは、途中で止まって中身が足りないフォルダを、入っていると誤って飛ばさないため（`package.xml` は部品の導入の最後にできる）

| 項目 | 値 |
|---|---|
| 取得元 | `https://dl.google.com/android/repository/commandlinetools-linux-16111833_latest.zip` |
| SHA-256 | `0877a1d048fe4a24efe2eff536ca4223f7adeb58648bb81909d33c446918cfa8` |
| 入れる部品 | `build-tools;36.0.0`・`platforms;android-37.0`（AGP が足りないと名前を出したもの） |

- 版・SHA-256・部品の名前は、スクリプトの先頭に変数でまとめて書く（更新するときに1か所で済むように）
- 部品を明示して入れる理由
  - AGP の自動ダウンロードは、ライセンスが未同意のため失敗した（進行役が確かめた）
  - 新しい cmdline-tools の `sdkmanager --licenses` は「不要」と出るだけで、ライセンスのファイルを作らない
  - `android sdk install` で入れると `licenses/android-sdk-license` もでき、その後の `gradlew check` が通る
  - ライセンスのファイルがあれば、AGP は足りない部品を自分で入れる。それでも2つを明示するのは、取得をセットアップの時に済ませ、`check.sh` の初回を短くし、取得の失敗をビルドの失敗と分けるため
- `platform-tools` は明示しない。AGP が `gradlew check` の中で自動で入れる（進行役が確かめた。ログ：`Installing Android SDK Platform-Tools v.37.0.3`）
  - 明示しない理由：AGP が求める版に任せられ、スクリプトで版を追いかけなくてよいため
  - このため、各セッションの最初の `check.sh` で `platform-tools` の取得が起きる
- `sdkmanager` は非推奨なので使わない。後継の `android sdk install` を使う
- 何度実行しても同じ結果になる（入っているものは飛ばす）
- 必要なコマンド（`curl`・`unzip`・`sha256sum`）がなければ、名前を出して止める（終了コード 2）
- 失敗したら 0 以外で終わる。失敗を握りつぶさない
- 秘密情報（トークンなど）は使わない・書かない
- AGP を上げて build-tools や platform の版が変わったら、このスクリプトの部品の名前も直す（`docs/cloud-setup.md` と ADR に書く）

### SDK をセッションごとに入れる方法の比較
コンテナはセッションごとに作り直されるので、毎回 SDK を入れる必要がある。**案 C を選ぶ。**

| 案 | 内容 | 良い点 | 気になる点 |
|---|---|---|---|
| A | クラウド環境の「セットアップスクリプト」に、SDK を入れる処理を全部書く | リポジトリを変えない。root で動き、Claude の起動前に終わる。PC の Claude Code には影響しない | 中身が git に残らず、PR でレビューできない。AI からも中身が見えない。開発者が環境の設定に手で貼る必要がある |
| B | リポジトリの `.claude/settings.json` に SessionStart フックを書き、そこから入れる | git に残り、レビューできる。環境の設定を変えなくてよい | PC のセッションでも動くので、クラウドかどうかの判定が要る。再開（resume）のたびにも動きうる。起動のたびに通信する処理が設定ファイルに入る。Claude 以外の AI には効かない |
| C | 入れる処理は `scripts/setup-android-sdk.sh`（リポジトリ）に書き、セットアップスクリプトはそれを呼ぶ数行だけにする | 処理が git に残り、PR でレビューできる。PC には影響しない。Claude 以外の AI や手でも同じスクリプトを使える | 開発者が環境の設定に数行を貼る必要がある |

- C が成り立つことは進行役が確かめた。セットアップスクリプトは、リポジトリの clone の後、Claude が始まる前に root で動く
- ただし作業ディレクトリはリポジトリの親で、リポジトリは相対パス `MemoApp/` にある
- セットアップスクリプトに貼る内容は次のとおり。`docs/cloud-setup.md` に書く

```bash
if [ -f MemoApp/scripts/setup-android-sdk.sh ]; then
  bash MemoApp/scripts/setup-android-sdk.sh || echo "警告：Android SDK を入れられませんでした（docs/cloud-setup.md）" >&2
fi
```

- `if [ -f MemoApp/scripts/setup-android-sdk.sh ]` で囲むのは、リポジトリがないセッションや、T013 がまだ入っていないブランチのセッションで、セットアップが失敗しないようにするため
- SDK の導入が失敗しても、セットアップは止めずに続ける（`|| echo ...`）
  - 理由：セットアップが止まるとセッションが始まらず、SDK の要らない作業（書類の作業など）もできなくなるため
  - 失敗は、警告と `check.sh` の結果（終了コード 2、または Gradle の SDK のエラー）で分かる。AI は環境の問題として報告する
- `ANDROID_HOME` は渡さない。`setup-android-sdk.sh` の既定（`/opt/android-sdk`）と `check.sh` の候補 3 が同じ場所なので、そろう

### 書類の書き換え

#### AGENTS.md
- 見出し「コマンド（Windows / PowerShell）」を「コマンド」にし、表を PC とクラウドの2列にする

| 目的 | PC（Windows / PowerShell） | Linux・クラウド（bash） |
|---|---|---|
| lint＋単体テスト（完了報告の前に必ず実行） | `powershell -ExecutionPolicy Bypass -File scripts\check.ps1` | `bash scripts/check.sh` |
| 単体テストだけ | `powershell -ExecutionPolicy Bypass -File scripts\check.ps1 -x lint` | `bash scripts/check.sh -x lint` |
| デバッグビルド | `.\gradlew.bat assembleDebug`（`ANDROID_HOME` が必要） | `./gradlew assembleDebug`（`ANDROID_HOME` が必要） |

- 表の下に次の2行を足す
  - 「この書類と `.claude/agents/` で `scripts\check.ps1` と書いたところは、Linux では `bash scripts/check.sh` に読み替える（引数も同じ）」
  - 「Linux では `scripts/check.sh` が Java 21 と `ANDROID_HOME` を自動で決める。SDK の入れ方は `docs/cloud-setup.md`」
- 「作業の進め方」「失敗したときの扱い」の `scripts\check.ps1` は、上の読み替えの1行で済ませ、書き換えない（差分を小さくするため）
- 「失敗したときの扱い」の「環境の問題」に、次の2つを例として足す
  - `check.sh` の終了コード 2
  - Maven Central の一時的な 429。数分おいて1回だけ流し直してよい。流し直しは「自分で直してよい（最大3回）」の回数に数えない

#### CLAUDE.md
「シェルは PowerShell が主。`scripts\check.ps1` は PowerShell ツールで実行する」を次の2行に替える。
- 「PC（Windows）では、シェルは PowerShell が主。`scripts\check.ps1` は PowerShell ツールで実行する」
- 「クラウド（Linux。PowerShell ツールがない）では、`bash scripts/check.sh` を Bash ツールで実行する」

「2分を超えそうなときはバックグラウンドで実行する」は両方に当てはまるので、`check.sh` の名前も足す。クラウドでは Gradle と Robolectric のキャッシュがセッションごとに消えるので、毎回長くかかる見込み。

#### `.claude/agents/*.md`
| ファイル | 変えるか | 内容 |
|---|---|---|
| `test-writer.md` | 変える | `tools` に `Bash` を足す（今は `PowerShell` だけで、クラウドで `check.sh` を実行できない）。手順 4 に「Linux では `bash scripts/check.sh -x lint`」を足す |
| `implementer.md` | 変える | 手順 2 に「Linux では `bash scripts/check.sh`（AGENTS.md「コマンド」）」を1行足す。`tools` にはすでに `Bash` がある |
| `reviewer.md` | 変えない | `check.ps1` を実行しない |
| `planner.md` | 変えない | コマンドを実行しない |

- 全部の記述を2つ並べる案は選ばない。AGENTS.md の読み替えの1行で足り、書く場所が増えると食い違いやすいため
- `tools` の変更は担当の権限を広げる変更なので、開発者の承認が要る（確認したいこと 6）

#### `docs/security.md`
| 箇所 | 変更 |
|---|---|
| 秘密情報（6行目） | 「`ANDROID_HOME`（`scripts\check.ps1` が設定する）」を「`scripts\check.ps1`・`scripts/check.sh` が設定する」にする |
| 公開リポジトリのルール（12行目） | 「Linux のパスは `/opt/android-sdk` や `$HOME` で書く」を足す |
| 事前に確認が必要な操作 | 行を足す：「クラウド環境の設定の変更（ネットワークの許可・セットアップスクリプト・環境変数）」。伝えること：変える項目と値。設定は開発者が行う |
| 確認なしでしてよい操作 | `scripts/check.sh` の実行を足す。`scripts/setup-android-sdk.sh` のクラウドのコンテナでの実行も足す（確認したいこと 5） |
| 確認なしでしてよい操作（31行目） | push の条件に `scripts/check.sh` が通った場合も含める |

- 環境変数の扱い：`check.sh` は自分のプロセスの中で `JAVA_HOME`・`ANDROID_HOME` を設定するだけで、`check.ps1` と同じ。「PC の設定の変更」には当たらない
- クラウドのコンテナはセッションごとに作り直され、PC の設定ではない。ただし環境の設定（ネットワークの許可・セットアップスクリプト）は次のセッションにも残るので、開発者が変える
- ネットワークの許可：開発者が足したのは `dl.google.com` だけで、それで足りた（Google の Maven も `dl.google.com/dl/android/maven2` にある）。許可の追加は AI が行わず、必要な宛先を報告する
- 通信権限（`INTERNET`）の禁止はアプリの話で、このタスクは変えない（Manifest は触らない）

#### `docs/cloud-setup.md`（新規）
次の節を書く。
- 前提：Linux のクラウドセッション、Java 21 が `PATH` にある、PowerShell はない
- ネットワークの許可：宛先の表

| 宛先 | 使い道 | 許可 |
|---|---|---|
| `dl.google.com` | cmdline-tools・SDK の部品・Google の Maven（`dl.google.com/dl/android/maven2`） | 開発者が足した |
| `services.gradle.org` | Gradle の本体 | もとから届く |
| `repo.maven.apache.org`・`repo1.maven.org`（Maven Central） | 依存・Robolectric の android-all | もとから届く |
| `plugins.gradle.org` | Gradle のプラグイン | もとから届く |

- セットアップスクリプトに貼る内容（案 C の3行）と、設定の場所。作業ディレクトリがリポジトリの親であること
- 入れる部品（`build-tools;36.0.0`・`platforms;android-37.0`）と、AGP を上げたときに直す場所
- `platform-tools` は AGP が `gradlew check` の中で自動で入れる（ライセンスのファイルがあるため）
- ライセンス：`android sdk install` で入れると `licenses/android-sdk-license` ができる。`sdkmanager --licenses` ではできない
- 手で入れるとき：root で `bash scripts/setup-android-sdk.sh` を実行する
- 確かめ方：`bash scripts/check.sh` が通ること
- よくある失敗

| 症状 | 原因 | 対処 |
|---|---|---|
| `$'\r'` のエラー | 改行コードが CRLF | T012 の `.gitattributes` を確かめる |
| `check.sh` の終了コード 2 | Java 21 か SDK がない | セットアップスクリプトの設定を確かめる |
| ライセンス未同意で AGP が部品を取れない | `licenses/` がない | `setup-android-sdk.sh` を流し直す |
| セットアップの警告「Android SDK を入れられませんでした」の後、Gradle が SDK のエラーで失敗する | SDK の導入が途中で止まった | root で `setup-android-sdk.sh` を流し直す。`cmdline-tools/latest が不完全です` と出たら、そのフォルダを消してから流し直す（消すのは開発者の承認を得てから） |
| Maven Central が HTTP 429 | プロキシ経由の一時的な制限 | 数分おいて流し直す |
| 初回がとても遅い | SDK・Gradle・Robolectric をセッションごとに取り直す | バックグラウンドで実行する |

## 変更するファイル
| ファイル | 追加/変更/削除 | 内容 |
|---|---|---|
| `scripts/check.sh` | 追加 | 「`scripts/check.sh` の仕様」のとおり。実行権限（`100755`）を付ける |
| `scripts/setup-android-sdk.sh` | 追加 | 「`scripts/setup-android-sdk.sh` の仕様」のとおり。実行権限を付ける |
| `docs/cloud-setup.md` | 追加 | クラウド環境の設定と SDK の入れ方 |
| `docs/adr/T013_cloud-check.md` | 追加 | `check.sh` を別に作る判断・SDK の入れ方（案 A〜C）・部品を明示して入れる理由（AGP の自動ダウンロードはライセンス未同意で失敗する）・終了コード 2 の判断を残す |
| `AGENTS.md` | 変更 | 「コマンド」の表を2列にする。読み替えの1行と、Linux の Java・SDK の1行を足す。「失敗したときの扱い」の「環境の問題」に、`check.sh` の終了コード 2 と、Maven Central の一時的な 429（数分おいて1回だけ流し直してよい。「最大3回」に数えない）の例を足す |
| `CLAUDE.md` | 変更 | 「シェルは PowerShell が主」の行を PC とクラウドの2行に分ける |
| `.claude/agents/test-writer.md` | 変更 | `tools` に `Bash` を足す。手順 4 に Linux のコマンドを足す |
| `.claude/agents/implementer.md` | 変更 | 手順 2 に Linux のコマンドを1行足す |
| `docs/security.md` | 変更 | 「`docs/security.md`」の節の表のとおり |
| `docs/progress.md` | 変更 | T013 の状態・着手日・計画へのリンク（計画担当は `docs/plans/` 以外を書き換えないため、進行役か次の担当が行う） |

- `scripts/check.ps1` は変えない
- `.claude/settings.json` は作らない（案 C のため。案 B に替えるときだけ作る）

## 依存ライブラリ・DB・権限の変更
- 依存ライブラリ（`libs.versions.toml`）の追加・更新：なし
- DB スキーマの変更：なし
- `AndroidManifest.xml` の権限の変更：なし
- **ライブラリではないが、開発者の承認が要るもの**

| 項目 | 内容 | 理由 |
|---|---|---|
| Android SDK cmdline-tools の取得元と版 | `dl.google.com` の `commandlinetools-linux-16111833_latest.zip`。SHA-256 `0877a1d048fe4a24efe2eff536ca4223f7adeb58648bb81909d33c446918cfa8` を照合する。ただし zip の `bin/android` は起動役で、`~/.android/bin/android-cli` がなければ本体（`dl.google.com/android/cli/latest/android-cli`）を取得して実行する（実際にはセッションごとに1回取得する）。本体はハッシュで照合せず、版も「latest」で変わる（2026-12-03 開発者が受け入れ） | ビルドの道具を外から取って実行するため |
| SDK の部品 | `setup-android-sdk.sh` が `build-tools;36.0.0`・`platforms;android-37.0` を入れる。`platform-tools` は AGP が `gradlew check` の中で自動で入れる（ライセンスのファイルがあるため。版は AGP が決める。確かめたときは 37.0.3） | AGP が必要とする部品を外から取るため |
| Android SDK のライセンス | `android sdk install` は、確認なしに `licenses/android-sdk-license` を作る。つまり Android SDK のライセンスに同意したことになる | 同意は開発者が行う。承認をもって同意とするか決めたい |
| クラウド環境の設定 | セットアップスクリプトに3行を足す。ネットワークの許可は `dl.google.com` を足し済みで、これ以上足さない | 環境の設定は開発者だけが変える |
| 担当の権限 | `test-writer` の `tools` に `Bash` を足す | 担当ができることが増えるため |

## リスク
- T012 より先に入ると、`check.sh` が CRLF になり bash で動かない。T012 のマージを待つ
- セットアップスクリプトの作業ディレクトリ（リポジトリの親）やリポジトリのフォルダ名が変わると、`MemoApp/` の相対パスが外れる。`if [ -f MemoApp/scripts/setup-android-sdk.sh ]` で囲むので失敗はしないが、SDK が入らず `check.sh` が終了コード 2 になる
- SDK の導入が途中で失敗しても、セットアップは続く。`/opt/android-sdk` だけができていると、`check.sh` は 2 にならず、Gradle が SDK のエラーで失敗する。`docs/cloud-setup.md` の「よくある失敗」に書く
- コンテナが毎回作り直されるので、SDK・Gradle・Robolectric の取得で毎回時間がかかる。`check.sh` はバックグラウンドで実行する
- Maven Central が一時的に 429 を返し、`check.sh` が失敗することがある。ビルドの失敗と見間違えないよう、扱いを書類に書く
- AGP を上げると、必要な build-tools・platform の版が変わる。`setup-android-sdk.sh` を直し忘れても、ライセンスのファイルがあれば AGP が自動で入れるので、ビルドは通る見込み。ただし取得が毎回 `check.sh` の初回に混ざり、遅くなる。AGP を上げるタスクで部品の名前も直す
- `/opt/android-sdk` は root でないと書けない。セットアップスクリプトは root で動くので入れられる。セッション中に手で入れ直すときも root が要る
- 書類（AGENTS.md・CLAUDE.md・担当の指示）を変えるので、全担当の手順が変わる。PC での手順は変えない（`check.ps1` の行はそのまま残す）
- T002 は、T013 の後に `check.sh` のコメントと AGENTS.md の `check.sh` の行を `-x lint -x ktlintCheck` に直す前提でいる。T013 で `check.sh` の先頭のコメントや AGENTS.md の表の形を計画から変えたときは、T002 の計画に伝える

## テスト方針
- このタスクには spec.md の受け入れ条件（F番号）がない。このため、F番号付きのテストは書かない
- 代わりに、次の確認項目（V-1〜V-12）で確かめる。実装担当がクラウドで実行し、結果を報告に書く（V-10 は開発者が PC で行う）

| 受け入れ条件 | テスト（クラス名・テスト名） | 種類（単体/Robolectric UI） |
|---|---|---|
| 該当なし（F番号なし） | — | — |
| V-1 クラウドで `check.sh` が通る | SDK を入れた状態で `bash scripts/check.sh` を実行し、終了コード 0 で、既存の `MainActivityTest` が通る | 手で実行（クラウド） |
| V-2 引数がそのまま渡る | `bash scripts/check.sh -x lint --dry-run` の出力に `lint` のタスクがなく、`test` のタスクがある | 手で実行（クラウド） |
| V-3 Gradle の失敗の終了コードが返る | `bash scripts/check.sh 存在しないタスク名` の終了コードが 0 以外で、2 ではない（Gradle の終了コード） | 手で実行（クラウド） |
| V-4 指定した `ANDROID_HOME` がないとき | `ANDROID_HOME=/nonexistent bash scripts/check.sh` で、メッセージが出て終了コード 2。Gradle が動かない | 手で実行（クラウド） |
| V-5 SDK がどこにもないとき | `/opt/android-sdk` を `mv` で一時的に退避し、`ANDROID_HOME`・`ANDROID_SDK_ROOT` を外し、`HOME` を空の一時ディレクトリにして実行する。メッセージが出て終了コード 2 になることを確かめる。退避・実行・終了コードの記録・戻すまでを、1つのコマンドで行う（途中で失敗しても戻るように、`&&` ではなく `;` でつなぐ）。例：`mv /opt/android-sdk /opt/android-sdk.bak; (env -u ANDROID_HOME -u ANDROID_SDK_ROOT HOME="$(mktemp -d)" bash scripts/check.sh; echo "exit=$?"); mv /opt/android-sdk.bak /opt/android-sdk`。最後に `/opt/android-sdk` が戻ったことを確かめる（確認したいこと 13） | 手で実行（クラウド） |
| V-6 Java の決め方 | (1) `release` に `JAVA_VERSION="17"` と書いた偽の `JAVA_HOME` を渡しても、`PATH` の Java 21（候補 2）に切り替わって動く。(2) 偽の `JAVA_HOME` と `java` のない `PATH` で実行すると、標準エラー出力の Java の行が `/usr/lib/jvm/java-21-openjdk-amd64`（候補 3）になる。判定はこの行だけにし、Gradle が最後まで動くかは問わない。この環境は `/bin` が `/usr/bin` へのリンクで、`gradlew` が使う `ls`・`uname`・`xargs`・`sed` も `/usr/bin` にある。このため `java` のない `PATH` は、`check.sh` が使うコマンドだけのリンクを置いた一時ディレクトリで作る。(3) CRLF で `JAVA_VERSION="21"` と書いた偽の `JAVA_HOME` は 21 と判定される。(4) Java が1つもないときのメッセージと終了コード 2 は、実行では作りにくい（`/usr/lib/jvm` で見つかる。`/bin` が `/usr/bin` へのリンクの環境もある）ので、コードを読んで確かめる | 手で実行（クラウド）とコードの確認 |
| V-7 別のディレクトリから実行できる | `/tmp` などから `bash <リポジトリ>/scripts/check.sh --dry-run` が動く | 手で実行（クラウド） |
| V-8 SDK の入れ方が再現できる | 新しいクラウドセッションで、開発者が手を加えずにセットアップスクリプト（案 C）だけで SDK が入り、`licenses/android-sdk-license` ができ、V-1 が通る。`setup-android-sdk.sh` を2回実行しても、2回目は取得と部品の導入を飛ばす | 手で実行（クラウド。新しいセッションは進行役か開発者が開く）。セッションが clone するブランチに `setup-android-sdk.sh` がないと動かないので、マージの後でないと確かめられないことがある。そのときは、作業ブランチで `setup-android-sdk.sh` を手で（root で）実行して確かめ、新しいセッションでの確認はマージの後に開発者か進行役が行う |
| V-9 改行コードと実行権限 | `git ls-files --eol scripts/*.sh` が `i/lf w/lf`、`git ls-files -s scripts/*.sh` が `100755` | 手で実行 |
| V-10 PC の手順が変わらない | PC で `scripts\check.ps1` が今までどおり通る（`check.ps1` は変えていない） | 手で実行（PC。開発者） |
| V-11 個人情報を書いていない | 追加・変更したファイルに、個人名の入ったパス（`/home/<名前>`・`C:\Users\<名前>`）やメールアドレスがない | 手で実行（`git diff` を目で見る） |
| V-12 SHA-256 の照合が効く | スクリプトの SHA-256 を一時的に1文字変えて空の `ANDROID_HOME` に向けて実行すると、0 以外で止まり、`cmdline-tools/latest` ができない。確かめたら戻し、コミットしない | 手で実行（クラウド） |

- テスト担当の手順（新しいテストが失敗することを確かめる）は、このタスクでは当てはまらない（確認したいこと 7）
- `shellcheck` は入っていないので使わない。入れるのは道具の追加になるため、このタスクでは行わない

## 確認したいこと
1. 解決済み：cmdline-tools は `commandlinetools-linux-16111833_latest.zip`。SHA-256 は `0877a1d0…18cfa8`（全体は「`setup-android-sdk.sh` の仕様」）
2. 解決済み：AGP の自動ダウンロードはライセンス未同意で失敗した。このため `android sdk install` で `build-tools;36.0.0`・`platforms;android-37.0` を明示して入れる
3. 解決済み：セットアップスクリプトは clone の後に root で動く。案 C が成り立つ。作業ディレクトリはリポジトリの親なので、`if [ -f MemoApp/scripts/setup-android-sdk.sh ]` で囲んで呼ぶ
4. 解決済み：ネットワークの許可は `dl.google.com` だけで足りる。Maven Central の一時的な 429 は、環境の問題として扱いを書類に書く
5. 決定：`scripts/setup-android-sdk.sh` は、AI がクラウドのコンテナで承認なしに実行してよい（`docs/security.md` にこの扱いを書く）
6. 決定：実装担当は `AGENTS.md`・`CLAUDE.md`・`.claude/agents/test-writer.md`（`tools` に `Bash` を足す）・`.claude/agents/implementer.md`・`docs/security.md` を変えてよい
7. 決定：テスト担当の手順を飛ばし、実装担当が V-1〜V-12 を確かめる（T002 の計画と同じ扱い）
8. 決定：環境の問題の終了コードは、`check.sh` が 2、`check.ps1` が 1（`throw`）のままでよい。そろえるなら別のタスクにする
9. 決定：`ANDROID_HOME` の候補に Linux 版 Android Studio の既定（`$HOME/Android/Sdk`）を入れる
10. 決定：T012 のマージの後に、T013 の作業ブランチを作って着手する
11. 決定：この計画の承認を、Android SDK のライセンスへの同意とする（`android sdk install` は確認なしにライセンスのファイルを作る）
12. 決定：Maven Central の 429 のときは、AI が数分おいて1回だけ流し直してよい（「最大3回」の回数に数えない）
13. 決定：V-5 で、実装担当がクラウドのコンテナの `/opt/android-sdk` を `mv` で一時的に退避し、確かめたらすぐ戻してよい
14. 決定：セットアップスクリプトで SDK の導入が失敗しても、止めずに警告を出して続ける（止めるとセッションが始まらないため）

## 確認の結果（実装担当・2026-12-03・クラウド）
| 項目 | 結果 | 確かめたこと |
|---|---|---|
| V-1 | 通った | `bash scripts/check.sh` が終了コード 0（`BUILD SUCCESSFUL`）。`MainActivityTest` が通り（1件・失敗 0）、`:app:lint` も動いた。それまでに Maven Central の HTTP 429 で3回失敗した。1回目は Gradle の依存（`kotlin-build-tools-compat`）、2回目と3回目は Robolectric の android-all（`repo1.maven.org`）。どれも数分おいて流し直した。`platform-tools` は AGP が自動で入れた（`Installing Android SDK Platform-Tools`） |
| V-2 | 通った | `bash scripts/check.sh -x lint --dry-run` の出力に `:app:lint` がなく、`:app:testDebugUnitTest` がある。引数なしの `--dry-run` では `:app:lint` が出る |
| V-3 | 通った | `bash scripts/check.sh 存在しないタスク名` が「Task not found」で終了コード 1 |
| V-4 | 通った | `ANDROID_HOME=/nonexistent` でメッセージが出て終了コード 2。Gradle は動かない。`ANDROID_SDK_ROOT=/nonexistent` も同じ（メッセージは `ANDROID_SDK_ROOT に設定された…`） |
| V-5 | 通った | `/opt/android-sdk` を退避して実行し、メッセージが出て終了コード 2。その後 `/opt/android-sdk` が戻ったことを確かめた |
| V-6 | 通った | (1) `JAVA_VERSION="17.0.2"` の偽の `JAVA_HOME` で `PATH` の Java 21 に切り替わり、`--dry-run` が通った。(2) 偽の `JAVA_HOME` と `java` のない `PATH` で、Java の行が `/usr/lib/jvm/java-21-openjdk-amd64`。(3) CRLF の `JAVA_VERSION="21"` は 21 と判定された。(4) Java がないときの終了コード 2 はコードで確かめた。あわせて、空の `JAVA_HOME` が未設定と同じに扱われることも確かめた |
| V-7 | 通った | `/tmp` から `bash <リポジトリ>/scripts/check.sh --dry-run` が通った |
| V-8 | 一部（残りはマージの後） | 作業ブランチで root で `setup-android-sdk.sh` を実行し、cmdline-tools・2つの部品・`licenses/android-sdk-license` ができた（約8秒）。2回目は取得と導入を飛ばした。新しいセッションでの確認は、マージの後に開発者か進行役が行う |
| V-9 | 通った | `git ls-files --eol scripts/*.sh` が `i/lf w/lf`、`git ls-files -s scripts/*.sh` が `100755` |
| V-10 | 通った（PC で開発者が確かめた。2026-12-03） | Windows PowerShell 5.1 で、作業ブランチ（e268f80）を `git switch` して確かめた。`scripts` フォルダの中から `powershell -ExecutionPolicy Bypass -File check.ps1` を実行し、`BUILD SUCCESSFUL in 27s`（39 actionable tasks: 17 executed, 22 up-to-date）。`:app:lintReportDebug` も動いた。`scripts` の中から実行しても通ったので、スクリプトの1つ上に移ってから Gradle を呼ぶ動きも PC で確かめられた |
| V-11 | 通った | 差分に `/home/`・`C:\Users`・メールアドレスがない（`git diff` を検索し、目でも見た） |
| V-12 | 通った | SHA-256 を1文字変えた写しをリポジトリの外に作り、空の `ANDROID_HOME` に向けて実行した。終了コード 1 で止まり、`cmdline-tools/latest` はできず、一時ディレクトリも消えた |

- ほかに確かめたこと：`cmdline-tools/latest` だけがあって `bin/android` がないとき、「不完全です」と出て終了コード 1。`curl` がないとき、名前を出して終了コード 2
- レビューの後に直した2点も確かめた。V-2・V-4〜V-7 は直した後にもう一度流し、同じ結果になった
  - 相対パスの `JAVA_HOME`・`ANDROID_HOME`（`/usr/lib/jvm` から `java-21-openjdk-amd64`・`../../../opt/android-sdk`）を絶対パスに直し、`--dry-run` が通った。直す前は Gradle が `JAVA_HOME is set to an invalid directory` で失敗した
  - 最後の行に改行がない `release`（`JAVA_VERSION="21"`）を 21 と判定した。直す前は読めず、候補 2 に進んでいた
