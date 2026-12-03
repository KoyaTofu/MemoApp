# 実装計画 T002：ktlint の導入

- 対象の仕様：`docs/spec.md` の該当なし（開発の土台のタスク。受け入れ条件 F番号はない）
- 対象のタスク：`docs/tasks.md` の T002
- 状態：承認済み
- 承認：2026-12-03（再承認。前回の承認も 2026-12-03。V-5 の失敗を受けて計画を変えたため、承認を取り直した。変えた点は「計画の変更（再承認）」の節）

## 前提
- `docs/tasks.md` の順は T012 → T013 → T002 である
- T012（文字コードと改行。計画は `docs/plans/T012_encoding.md`）が `main` にマージされている
  - `.gitattributes`：`* text=auto eol=crlf`。作業ツリーは Windows でも Linux でも CRLF になる（`gradlew`・`*.sh` は LF）
  - `.editorconfig`：`[*]` に `charset = utf-8`・`end_of_line = crlf`・`insert_final_newline = true`・`trim_trailing_whitespace = true` がある。`[*.{kt,kts}]` に `indent_style = space`・`indent_size = 4` がある
  - `scripts/check.ps1` は BOM 付きの UTF-8・CRLF になっている
- T013（クラウドでの検証。計画は `docs/plans/T013_cloud-check.md`）が `main` にマージされている
  - `scripts/check.sh` がある。引数をそのまま `gradlew check` に渡す
  - AGENTS.md の「コマンド」の表は、PC（`check.ps1`）と Linux（`check.sh`）の2列になっている
  - `.claude/agents/test-writer.md` の手順 4 には、`check.ps1 -x lint` と Linux の `bash scripts/check.sh -x lint` が書かれている
- T002 の作業ブランチは、T012 と T013 が `main` にマージされてから、その `main` から作る

## 計画の変更（再承認）

### 経緯
- 前回の計画（2026-12-03 承認）は、単体テストだけのコマンドを `-x lint -x ktlintCheck` にする案 1 だった
- 実装担当が計画どおり ktlint-gradle 14.2.0・ktlint 1.8.0 を入れた
- ktlint の導入と既存のコードの整形は、作業ブランチ `feature/T002_ktlint` のコミット 83c5a37 にある
- 同じブランチの c7804f2 は「T013 を完了にする」書類だけのコミットで、ktlint とは関係ない
- 引数なしの `bash scripts/check.sh` は通った。V-1〜V-4・V-6〜V-9 も通った
- V-5 が失敗した。`bash scripts/check.sh -x lint -x ktlintCheck --dry-run` に、ktlint の名前のタスクが30個残った

### 前提の誤り
- 前回の計画は「ktlint-gradle は `ktlintCheck` を `check` に直接つなぐ」と考えていた。14.2.0 では違った
- 14.2.0 は、ソースセットごとの検査タスク（`ktlint*SourceSetCheck`）を `:app:check` に直接つなぐ
- ルートの `:check` は、`:ktlintKotlinScriptCheck` に直接依存する
- `ktlintCheck` はこれらをまとめるだけのタスクで、`check` からは使われない。このため `-x ktlintCheck` は何も外さない

### 変えた点と理由
- 開発者が案 2 を選んだ。単体テストだけのコマンドは `-x lint` のまま変えない
- そのかわり、AGENTS.md の説明を「ktlint＋単体テスト（Android lint を除く）」に変える
- ビルドの設定（`build.gradle.kts`）は変えない。ktlint を止める設定は足さない
- 理由：コマンドも設定も増やさずに、説明を実際の動きに合わせられる
- 途中で案 4（Gradle のプロパティ `skipKtlint` で ktlint を止める）も検討したが、開発者が採らなかった（「`-x lint` で ktlint が止まるか」の節）
- 依存（ライブラリ・プラグイン）は増やさない

### 変えた箇所（前回の承認版から）
| 節 | 変えた内容 |
|---|---|
| 冒頭 | 「状態」を「承認待ち」に戻し、「承認」欄を再承認待ちにした |
| 計画の変更（再承認） | この節を新しく足した |
| プラグインの選び方 | A の行の「良い点」を、14.2.0 の実際のつなぎ方（検査タスクを `check` に直接つなぐ）に合わせた。表の下に「V-2 は実装で通った」を足した |
| 検査の範囲 | 「ルートの `ktlintCheck` が `check` につながる」を「ルートの検査タスクが `check` につながる」に直した（表は前回のまま） |
| `-x lint` で ktlint が止まるか | 14.2.0 のつなぎ方を書き、案 1 が効かなかったことを足した。選ぶ案を案 1 から案 2 に変えた。表の案 1〜3 の文面を 14.2.0 に合わせた。案 4 を「採らなかった案」として足した。表の下の3つの箇条書き（案 1 の前提と、案 1 に合わせた直し方）を消し、「案 2 の進め方」に置き換えた |
| 変更するファイル | 実装済みの行に「実装済み」と書いた。AGENTS.md・`.claude/agents/test-writer.md`・ADR の行を案 2 に合わせた。`scripts/check.ps1`・`scripts/check.sh` は先頭のコメントだけで、これ以上変えないとした。`check.sh` の行の「説明があれば」の条件を外した。ADR の行から「`-x lint` の扱い」を「残り」に移した。既存の `.kt`・`.kts` の行の「必要なときだけ」を外した。`docs/cloud-setup.md` の行を消した（直す箇所がないため）。この計画の末尾に「## 確認の結果」を足す行を足した |
| 依存ライブラリ・DB・権限の変更 | 「前回の承認から変わらない」と書いた。V-2 を確かめた後の書き方にした。「今回の変更（案 2）で増える依存はない」を足した |
| リスク | 案 1 の前提のリスクを、案 2 のリスク（単体テストだけのコマンドが整形の違反で失敗する）に置き換えた |
| テスト方針 | 流し直す範囲を決めた。V-5 を案 2 の確かめ方に書き直した。V-6 を V-5 と同じ実行で確かめる形にし、ルートと `:app` の両方を見るようにした。「自動テストで確かめられないもの」に、PC での `check.ps1 -x lint`（任意）を足した。変えないファイルを変える必要が出たら止めることと、「確認の結果の書き方」を足した |
| 確認したいこと | 3・4 を案 2 に合わせて書き直した。6（テスト担当の指示の書き方）と 7（確認の結果の書き方）を足した。どちらも開発者が決めた |

## 設計方針

### 全体
- ktlint を Gradle プラグインで入れ、`check` タスクから動くようにする
- これで `check.ps1`・`check.sh`（中身は `gradlew check`）だけで、Android lint・ktlint・単体テストがまとめて動く
- ktlint の規則の設定は、T012 で作られたルートの `.editorconfig` に書き足す
- 選んだプラグインと書式の理由は ADR `docs/adr/T002_ktlint.md` に残す

### プラグインの選び方
| 案 | 版 | 良い点 | 選ぶか |
|---|---|---|---|
| A `org.jlleitschuh.gradle.ktlint`（ktlint-gradle） | 14.2.0 | ktlint 専用で設定が少ない。検査タスクを `check` に自動でつなぐ。`.editorconfig` を読む | **選ぶ（第一候補）** |
| B `com.diffplug.spotless`（Spotless の ktlint） | 8.12.0 | 対象のファイルを glob で明示できる。Kotlin プラグインの有無に左右されにくい | 予備。A が AGP 9 で動かないときだけ使う |
| C ktlint の CLI を `check.ps1`・`check.sh` から直接呼ぶ | — | Gradle に依存を足さない | 選ばない。CLI の配布物を PC とクラウドの両方に入れる必要がある |

- A を選ぶ。ただし AGP 9 は Kotlin を内蔵していて、`org.jetbrains.kotlin.android` を適用していない
- A は Kotlin プラグインを手がかりにソースを探す。AGP 9 の内蔵 Kotlin でソースを見つけられるかは、実装のときに確かめる（「テスト方針」の V-2。実装で通った）
- A で `.kt` を検査できなければ、実装を止めて報告する。B に替えるのは依存の変更なので、計画を直して承認を取り直す

### 検査の範囲（ルートにもプラグインを適用する）
`*.gradle.kts` を検査するため、プラグインを `app` とルートの両方に適用する。

| 対象 | どこで検査するか |
|---|---|
| `app/src/main`・`app/src/test` の `.kt` | `app` のプラグイン（`ktlintMainSourceSetCheck` など） |
| `app/build.gradle.kts` | `app` のプラグイン（`ktlintKotlinScriptCheck`） |
| ルートの `build.gradle.kts`・`settings.gradle.kts` | ルートのプラグイン（`ktlintKotlinScriptCheck`） |

- ルートの `build.gradle.kts` には `alias(libs.plugins.ktlint)` を書く（`apply false` にしない）
- 今のルートの `build.gradle.kts` は `apply false` のプラグインだけで、`check` タスクがない
- このため、ルートの `build.gradle.kts` の `plugins {}` に `base` プラグインを必ず足して `check` を作る。`base` は Gradle 組み込みで、依存の追加ではない
- ルートの検査タスクが `check` につながることを V-7 で確かめる
- `settings.gradle.kts` が検査の対象に入るかは、V-7 で確かめる。入らなければ、ルートの `ktlint` の設定で対象に足す。足せなければ報告する
- 選ばなかった案：対象を `app/build.gradle.kts` だけにする。設定は少ないが、ルートの2つの `.kts` が整形の決まりから外れるため
- `build/` の下の生成コードは検査しない（プラグインの既定で外れることを確かめる。外れなければ `filter` で除く）

### ktlint の設定（`.editorconfig` に足す内容）
- `[*]` の値（`charset`・`end_of_line`・`insert_final_newline`・`trim_trailing_whitespace`）は T012 のものを使う。T002 では書き換えない・上書きしない
- 同じ名前の節を2つ作らない。T012 で作られた `[*.{kt,kts}]` の節に、次の2行を書き足す

| 節 | 設定 | 値 | 理由 |
|---|---|---|---|
| `[*.{kt,kts}]`（既存の節に追記） | `ktlint_code_style` | `android_studio` | Android の Kotlin スタイルガイドに沿う。Android Studio の自動整形とぶつかりにくい。T012 の `indent_size = 4` とも合う |
| `[*.{kt,kts}]`（既存の節に追記） | `ktlint_function_naming_ignore_when_annotated_with` | `Composable` | Compose の関数名は大文字で始める（`AppRoot`・`MemoAppTheme`）。この例外がないと `function-naming` 規則で失敗する |

テストのソースには、新しい節を1つ足す。`[*.{kt,kts}]` より後ろに置く（`.editorconfig` は後ろの節が優先されるため）。

| 節 | 設定 | 理由 |
|---|---|---|
| `[app/src/test/**/*.kt]`（新しく足す） | `ktlint_standard_function-naming = disabled` | テスト名を日本語で書く（例：`起動するとアプリ名が表示される`）。`function-naming` は英小文字始まりを求めるため、テストでは止める |

- テストで止めるのは `function-naming` だけにする。ほかの規則はテストにも効かせる
- `ktlint_official` を選ばない理由：規則が厳しく、Android Studio の既定の整形と食い違う箇所が増えるため
- コードスタイルは `.editorconfig` の `ktlint_code_style` だけで決める。ktlint-gradle の `ktlint { android.set(...) }` の設定は使わない（決める場所を1つにするため。ADR にも書く）
- 日本語のテスト名の行が長くなり `max-line-length` に当たるかもしれない。当たったら、規則を止めずにテスト名を短くするか改行で直す。直せないときは報告する

### 改行（CRLF）と ktlint
- 作業ツリーの `.kt`・`.kts` は CRLF である（T012）
- `ktlintFormat` は `.editorconfig` の `end_of_line = crlf` を見て改行を決める見込みである。これが正しければ、整形しても改行だけの差分は出ない
- 版によって動きが違うかもしれない。V-1（CRLF のまま検査が通る）と V-8（`ktlintFormat` の後も作業ツリーが CRLF のまま）で確かめる
- `eol=crlf` のもとでは、`git status`・`git diff` は作業ツリーの改行の違いを見ない。改行は `git ls-files --eol` の `w/` の欄で確かめる

### `-x lint` で ktlint が止まるか
- 止まらない。`-x lint` は Android lint の `lint` タスク（と、それにだけ必要なタスク）を外すだけである
- ktlint-gradle 14.2.0 は、ソースセットごとの検査タスクを `:app:check` に、`:ktlintKotlinScriptCheck` をルートの `:check` に直接つなぐ。このため `-x lint` でも ktlint は動く
- `-x ktlintCheck` でも止まらない（「計画の変更（再承認）」の節。V-5 の失敗で分かった）
- このままだと、AGENTS.md の説明「単体テストだけ」が正しくなくなる

対応の案は次のとおり。**案 2 を選ぶ（開発者が選んだ）。**

| 案 | 内容 | 良い点 | 気になる点 |
|---|---|---|---|
| 1 | 単体テストだけのコマンドを `-x lint -x ktlintCheck` に変える | — | **14.2.0 では ktlint が外れない（V-5 で失敗）。採らない** |
| 2 | コマンドは `-x lint` のまま変えず、説明を「ktlint＋単体テスト（Android lint を除く）」に変える | コマンドもビルドの設定も変わらない | 説明の意味が変わる。テスト担当の「新しいテストが失敗する」確認に、整形の失敗が混ざることがある |
| 3 | ktlint の検査タスクを `check` から外し、`lint` にぶら下げる | コマンドも説明も変わらない | プラグインの既定の動きを曲げる設定が要り、分かりにくい |
| 4 | Gradle のプロパティ `skipKtlint` があれば ktlint のタスクを止める。コマンドを `-x lint -PskipKtlint` に変える | 説明「単体テストだけ」が正しいまま残る | **検討したが、開発者が採らなかった。** ルートと `app` の両方の `build.gradle.kts` に設定が増える。値を見ない作りでは `-PskipKtlint=false` でも止まる。コマンドが長くなる |

#### 案 2 の進め方（実装担当への方針）
- ビルドの設定（ルートと `app` の `build.gradle.kts`）は、実装済みの内容から変えない
- AGENTS.md の「コマンド」の表の「単体テストだけ」の行は、PC・Linux ともコマンドを `-x lint` のまま残す。「目的」の列だけを「ktlint＋単体テスト（Android lint を除く）」に変える。隣の「Android lint＋ktlint＋単体テスト」の行と「＋」の書き方をそろえる
- `.claude/agents/test-writer.md` の手順 4 のコマンドも `-x lint` のまま残す。ktlint も動くことと、ktlint で落ちたときの直し方を書き足す（書く文は確認したいこと 6）
- 整形の違反を先に直さないと、`test` のタスクが実行されないことがある。`check.ps1`・`check.sh` は `--continue` を付けないため、Gradle は最初の失敗の後に新しいタスクを始めない
- `--continue` をスクリプトに足すことはしない（処理を変えないため。必要なら別のタスクで提案する）

### 既存のコードの扱い
- 既存の `.kt`・`.kts` が規則に合わないときは、`ktlintFormat` で直す
- 直すのは整形だけで、動きは変えない。直したファイルは報告に一覧で書く

## 変更するファイル
| ファイル | 追加/変更/削除 | 内容 |
|---|---|---|
| `gradle/libs.versions.toml` | 変更 | `[versions]` に `ktlintGradle = "14.2.0"` と `ktlint = "1.8.0"` を足す。`[plugins]` に `ktlint = { id = "org.jlleitschuh.gradle.ktlint", version.ref = "ktlintGradle" }` を足す（実装済み） |
| `build.gradle.kts`（ルート） | 変更 | `alias(libs.plugins.ktlint)` を適用する（`apply false` にしない）。`ktlint { version.set(libs.versions.ktlint) }` で本体の版を固定する。`check` を作るため、`base` を必ず足す（実装済み。これ以上変えない） |
| `app/build.gradle.kts` | 変更 | `alias(libs.plugins.ktlint)` を適用する。`ktlint { version.set(libs.versions.ktlint) }` で本体の版を固定する。必要なら `filter` で `build/` を除く（実装済み。これ以上変えない） |
| `.editorconfig` | 変更 | 既存の `[*.{kt,kts}]` の節に2行を足す。`[app/src/test/**/*.kt]` の節を足す。`[*]` とほかの節は変えない（実装済み） |
| `AGENTS.md` | 変更 | 「コマンド」の表：lint の行の説明に ktlint を含める。`ktlintFormat` の行を足す（PC：`.\gradlew.bat ktlintFormat`、Linux：`./gradlew ktlintFormat`。どちらも Java 21 と `ANDROID_HOME` が必要）。「コーディング規約」に「整形は ktlint（設定は `.editorconfig`）に従う」を1行足す（ここまで実装済み）。**残り**：「単体テストだけ」の行の「目的」の列を「ktlint＋単体テスト（Android lint を除く）」に変える。コマンドは PC・Linux とも `-x lint` のまま変えない |
| `.claude/agents/test-writer.md` | 変更 | **残り**：手順 4 のコマンド（`scripts\check.ps1 -x lint`・`bash scripts/check.sh -x lint`）は変えない。確認したいこと 6 の3項目を書き足す |
| `scripts/check.ps1` | 変更 | 先頭のコメントを「Android lint・ktlint・単体テストをまとめて実行する」に直す（実装済み。これ以上変えない）。処理は変えない。BOM 付きの UTF-8・CRLF を保つ（V-9） |
| `scripts/check.sh` | 変更 | 先頭のコメントを `check.ps1` と同じく「Android lint・ktlint・単体テスト」に直す（実装済み。これ以上変えない）。処理は変えない。LF と実行権限（`100755`）を保つ（V-9） |
| `docs/adr/T002_ktlint.md` | 追加 | プラグインの選び方・書式（`android_studio`）・例外の決め方・ルートへの適用（`base` を足す）を残す。「コードスタイルは `.editorconfig` の `ktlint_code_style` だけで決め、ktlint-gradle の `android` の設定は使わない」と1行書く（ここまで実装済み）。**残り**：「決定」の `TODO（要確認）` の行を、案 2（`-x lint` のまま。ktlint も動く）に書き換える。「検討した他の案」の表に、案 1（14.2.0 は検査タスクを `check` に直接つなぐため外れない）と案 4（ビルドの設定が増える。`-PskipKtlint=false` でも止まる）を足す。「結果」に、`-x lint` でも ktlint が動くこと、整形の違反は `ktlintFormat` で直すことを書く。TODO を案 2 に書き換えたら、状態を「承認済み」にする |
| 既存の `.kt`・`.kts` | 変更 | `ktlintFormat` による整形だけ（実装済み） |
| `docs/plans/T002_ktlint.md`（この計画） | 変更 | 完了のときに、実装担当が末尾に「## 確認の結果」の節を足す（T013 と同じ）。それより前の節は変えない。中身は「テスト方針」の「確認の結果の書き方」に従う |
| `docs/progress.md` | 変更 | T002 の状態・着手日・計画へのリンクを書く（計画担当は `docs/plans/` 以外を書き換えないため、進行役か次の担当が行う） |

## 依存ライブラリ・DB・権限の変更
- **追加する依存（開発者の承認が必要。前回の承認から変わらない）**

| 名前 | 種類 | 版 | 理由 |
|---|---|---|---|
| `org.jlleitschuh.gradle.ktlint`（ktlint-gradle） | Gradle プラグイン | 14.2.0 | ktlint を `check` から動かすため |
| `com.pinterest.ktlint:ktlint-cli`（ktlint 本体） | プラグインが取得するツール | 1.8.0 | 規則の版を固定し、環境で結果が変わらないようにするため |

- 版は進行役が調べた最新の安定版である。AGP 9 の内蔵 Kotlin で動くことは、実装のときに V-2 で確かめた
- 今回の変更（案 2）で増える依存はない。ビルドの設定も変えない
- アプリに入る依存（`implementation`）は増えない。ビルドのときだけ使う
- 予備の案 B（Spotless 8.12.0）に替えるときは、別に承認を取る
- `base` プラグインは Gradle 組み込みなので、依存の追加ではない
- DB スキーマの変更：なし
- `AndroidManifest.xml` の権限の変更：なし

## リスク
- AGP 9 の内蔵 Kotlin で ktlint-gradle がソースを見つけられず、何も検査しないまま「成功」になる。V-2 で必ず確かめる
- ルートに `base` とプラグインを適用しても、ルートの `check` につながらず `.kts` が検査されない。V-7 で確かめる
- `ktlintFormat` が `end_of_line = crlf` を無視して LF で書く。`eol=crlf` のもとでは `git diff` に出ないため、気づきにくい。V-8 で `git ls-files --eol` を見て確かめる。LF になったら止めて報告する（`.editorconfig` の `[*]` は変えない）
- 作業ツリーの改行は、`git add --renormalize` やブランチの切り替えでは変わらない。T012 より前から使っている作業ツリーには LF の `.kt` が残っていることがあり、V-1 が CRLF を確かめたことにならない。V-1 の前に改行を確かめる
- `scripts/check.ps1` を AI の編集ツールで保存すると、BOM が消えたり改行が LF になったりする。消えると Windows PowerShell 5.1 で日本語が文字化けする。V-9 で確かめる
- 既存のコードの整形で差分が出る。整形だけで動きは変えないが、差分が大きければ報告する
- 単体テストだけのコマンド（`-x lint`）でも ktlint が動く。整形の違反があると失敗し、`test` のタスクが実行されないことがある
  - テスト担当の「新しいテストが失敗する」確認に、整形の失敗が混ざる。テスト担当の指示に、ktlint で落ちたら直してから流し直すことを書く（確認したいこと 6）
  - 実装担当の「テストが通るまで直す」作業でも同じことが起きる。ktlint の失敗は lint エラーとして自分で直してよい（AGENTS.md「失敗したときの扱い」）
- 説明が「単体テストだけ」から変わるので、AGENTS.md を読む開発者・AI の受け取り方が変わる。コマンドは変わらないので、手順は変わらない
- 単体テストだけのコマンドが、ktlint の分だけ遅くなる
- 初回は ktlint 本体のダウンロードで時間がかかる。ダウンロードに失敗したら、環境の問題として報告する（AGENTS.md「失敗したときの扱い」）
  - ダウンロード（ktlint 本体・プラグイン・Maven Central など）は Gradle の中で行う。失敗すると、`check.sh` でも終了コード 2 ではなく Gradle の終了コード（ふつうは 1）になる
  - `check.sh` の終了コード 2 は、Java 21 か Android SDK が見つからず Gradle を呼ばなかったときだけである（T013）
  - このため、終了コードでは環境の問題とビルドの失敗を見分けられない。Gradle の出力のエラー文（ダウンロードや接続の失敗か）を見て判断し、報告に書く。扱いは T013 の計画の「ネットワークの一時的な失敗」の節に合わせる

## テスト方針
- このタスクには spec.md の受け入れ条件（F番号）がない。このため、F番号付きのテストは書かない
- 代わりに、次の確認項目（V-1〜V-9）で確かめる
- 「`check`」は `powershell -ExecutionPolicy Bypass -File scripts\check.ps1` または `bash scripts/check.sh` のことである。どちらか一方で確かめればよい
- 報告には、項目ごとに実行したコマンド（`check.ps1` と `check.sh` のどちらか）と結果を書く
- 再承認の後に流し直す範囲は、次のとおりにする
  - 残りの作業は書類（AGENTS.md・`.claude/agents/test-writer.md`・ADR）だけで、ビルドの設定・コード・スクリプトは変えない
  - このため、流し直すのは V-5・V-6（V-6 は V-5 (1) と同じ実行で確かめる）と、完了報告の前の引数なしの `check`（AGENTS.md の決まり）である
  - 引数なしの `check` は、V-1 の流し直しを兼ねる。V-1 と同じく、先に `git ls-files --eol` で `w/crlf` を確かめる
  - V-2〜V-4・V-7〜V-9 は、83c5a37 の時点で通った結果をそのまま使う
  - 残りの作業で `.kt`・`.kts`・`.editorconfig`・`gradle/`・`scripts/`・`build.gradle.kts` のどれかを変えたときは、V-1〜V-9 をすべて流し直す（一部だけにしない）
  - ただし、これらは確認したいこと 4 で「変えない」と決めたファイルである。これらを変える必要が出たら、止めて報告する（再承認が要る）
- 確認の結果の書き方（T013 と同じ）
  - 完了のときに、実装担当がこの計画の末尾に「## 確認の結果」の節を足して書く
  - 83c5a37 の時点の結果：V-2〜V-4・V-7〜V-9。コミットの番号を添える
  - 今回流した結果：V-1（引数なしの `check` で兼ねる）・V-5・V-6
  - 項目ごとに、実行したコマンド（`check.ps1` と `check.sh` のどちらか）と結果を書く。V-1 は、どちらの作業ツリーで行ったかも書く

| 受け入れ条件 | テスト（クラス名・テスト名） | 種類（単体/Robolectric UI） |
|---|---|---|
| 該当なし（F番号なし） | — | — |
| V-1 既存のコード（CRLF）で `check` が通る | 先に `git ls-files --eol '*.kt' '*.kts'` で、すべて `w/crlf` であることを確かめる。`w/lf` があれば、新しく clone したもの（クラウドを含む）で行う。そのうえで `check.ps1` または `check.sh` を引数なしで実行する（既存の `MainActivityTest` も通る）。報告には、どちらの作業ツリーで行ったかを書く | 手で実行（ビルドの確認） |
| V-2 ktlint が実際に `.kt` を検査している | `app/src/main` と `app/src/test` の `.kt` に一時的に違反（例：`import` の並びを崩す、行末の空白）を入れ、`check.ps1` または `check.sh` が ktlint で失敗することを確かめる。確かめたら違反を戻し、コミットしない | 手で実行 |
| V-3 Compose の関数名の例外が効く | 既存の `AppRoot`・`MemoAppTheme`（`@Composable` で大文字始まり）があっても V-1 が通る。報告では、`android_studio` が効いていること（`ktlint_official` だけで有効な規則に当たっていないこと）にも触れる | 手で実行 |
| V-4 日本語のテスト名の例外がテストにだけ効く | 既存の `MainActivityTest.起動するとアプリ名が表示される` があっても V-1 が通る。`app/src/main` に、大文字始まりで `@Composable` でない関数を一時的に作ると失敗する。確かめたら戻す | 手で実行 |
| V-5 `-x lint` で Android lint が外れ、単体テストは動く | (1) `check.ps1` または `check.sh` に `-x lint --dry-run` を付けて実行する。名前に `lint` を含み `ktlint` を含まないタスク（Android lint）がない（例：`grep -i lint \| grep -vi ktlint` が空。PowerShell は `Select-String lint \| Where-Object { $_ -notmatch 'ktlint' }`）。`test` のタスク（例：`:app:testDebugUnitTest`）がある。(2) `--dry-run` を付けずに `-x lint` で実行し、成功する（単体テストが実行され、失敗が0件） | 手で実行 |
| V-6 `-x lint` でも ktlint が動く（説明を変える根拠） | V-5 (1) と同じ出力を、大文字と小文字を区別せずに `ktlint` で探す。ルートの `:ktlintKotlinScriptCheck` と、`:app` の ktlint の検査タスク（例：`:app:ktlintMainSourceSetCheck`・`:app:ktlintKotlinScriptCheck`）の両方がある | 手で実行 |
| V-7 ルートの `.kts` が検査されている | V-6 の出力にルートの `:ktlintKotlinScriptCheck` がある。ルートの `build.gradle.kts` と `settings.gradle.kts` に一時的に違反を入れると、それぞれ `check` が失敗する。確かめたら戻す | 手で実行 |
| V-8 整形で改行も中身も変わらない | V-1 と同じ作業ツリー（`.kt`・`.kts` が `w/crlf`）で、コミットした後に `ktlintFormat`（PC は `.\gradlew.bat ktlintFormat`、Linux は `./gradlew ktlintFormat`）を実行する。(1) 改行：`git ls-files --eol '*.kt' '*.kts'` がすべて `w/crlf` のまま（`eol=crlf` のもとでは `git diff` は改行の違いを見ないため、これで確かめる）。(2) 中身：`git status` が「変更なし」で、`git diff` が空 | 手で実行 |
| V-9 `check.ps1` の BOM と CRLF が保たれている | `git ls-files --eol scripts/check.ps1` が `i/lf w/crlf`。T012 の V-4 と同じコマンドで BOM を確かめる：先頭の3バイトが `ef bb bf`（Bash：`head -c 3 scripts/check.ps1 \| od -An -tx1`、PowerShell：`[IO.File]::ReadAllBytes("<絶対パス>")[0..2]` が `239 187 191`）。Bash では `git ls-files \| xargs file \| grep -i bom` に出るのが `scripts/check.ps1` だけ。`check.sh` は `git ls-files --eol` が `w/lf`、`git ls-files -s` が `100755` のまま | 手で実行 |

- テスト担当の手順（新しいテストが失敗することを確かめる）は、このタスクでは当てはまらない。確認したいこと 2 を参照
- 自動テストで確かめられないもの：
  - Android Studio で開き、Gradle の同期が通ることを開発者が確かめる（任意）
  - PC で `powershell -ExecutionPolicy Bypass -File scripts\check.ps1 -x lint` を一度実行し、通ることを開発者が確かめる（任意。コマンドは前と同じなので、クラウドの V-5 で足りる見込み）

## 確認したいこと
1. 決定：書式は `android_studio` にする
2. 決定：テスト担当の手順を飛ばし、実装担当が V-1〜V-9 を確かめる（T012・T013 と同じ扱い）
3. 決定（再承認で変更）：案 2 にする。単体テストだけのコマンドは `-x lint` のまま変えず、説明を「ktlint＋単体テスト（Android lint を除く）」に変える。前回の案 1（`-x lint -x ktlintCheck`）は、ktlint-gradle 14.2.0 で ktlint が外れなかったため採らない。案 4（`-PskipKtlint`）は検討したが採らない
4. 決定（再承認で変更）：実装担当は、残りの作業として `AGENTS.md`・`.claude/agents/test-writer.md`・`docs/adr/T002_ktlint.md` を変えてよい。ルートと `app` の `build.gradle.kts`・`scripts/check.ps1`・`scripts/check.sh` は、実装済みの内容から変えない。ほかに変えてよいのは、この計画の末尾に足す「## 確認の結果」の節と、`docs/progress.md` の T002 の行（状態を変えた担当が書き換える。AGENTS.md の決まり。「変更するファイル」の `docs/progress.md` の行）だけである。`.kt`・`.kts`・`.editorconfig`・`gradle/`・`scripts/` を変える必要が出たら、止めて報告する（再承認が要る）
5. 決定：ルートの `build.gradle.kts` にも ktlint を適用し、ルートの `.kts` を検査対象に入れる。今のルートには `check` がないため、`base` プラグイン（Gradle 組み込み）を足す
6. 決定（開発者が決めた）：`.claude/agents/test-writer.md` の手順 4 のコマンドは変えず、次の3項目を足す
   - 「このコマンドでは ktlint も動く。ktlint で落ちたら `ktlintFormat`（PC：`.\gradlew.bat ktlintFormat`、Linux：`./gradlew ktlintFormat`。Java 21 と `ANDROID_HOME` が必要）で整形する。直せない違反は手で直し、流し直す」
   - 「新しいテストの失敗が、ktlint ではなく `test` のタスクで起きていることを確かめる」
   - 「整形で自分が書いたファイル以外が変わったら、戻して報告する」
   - 理由：Gradle は最初の失敗で止まるので、整形の失敗のままでは「新しいテストが失敗する」ことを確かめられない。書かないと、テスト担当が ktlint の失敗をテストの失敗と取り違えるおそれがある
7. 決定（開発者が決めた）：確かめ方の結果は、T013 と同じく、完了のときに実装担当がこの計画の末尾に「## 確認の結果」の節を足して書く（「テスト方針」の「確認の結果の書き方」）

## 確認の結果
- 確かめた環境：クラウド（Linux）の作業ツリー。`bash scripts/check.sh` で確かめた（Java 21：`/usr/lib/jvm/java-21-openjdk-amd64`、SDK：`/opt/android-sdk`）
- PC（Windows）での結果は、末尾の「PC（Windows）での結果」の節に書いた（開発者が確かめた）

### 83c5a37 の時点の結果
コミット 83c5a37（ktlint の導入と既存のコードの整形）の後に確かめた。

| 項目 | 実行したコマンド | 結果 |
|---|---|---|
| V-2 ktlint が `.kt` を検査している | `bash scripts/check.sh`（`app/src/main` と `app/src/test` に一時的な違反を入れて） | 通った。`app/src/main` に入れた行末の空白は `:app:ktlintMainSourceSetCheck` で、`app/src/test` に入れた `import` の並びの乱れは `:app:ktlintTestSourceSetCheck` で失敗した。AGP 9 の内蔵 Kotlin でもソースを見つけている。違反は戻した |
| V-3 Compose の関数名の例外が効く | `bash scripts/check.sh` | 通った。`AppRoot`・`MemoAppTheme` があっても成功した。整形では、`ktlint_official` で求められる末尾のカンマが「Unnecessary trailing comma」として消された。`android_studio` が効いている |
| V-4 日本語のテスト名の例外がテストにだけ効く | `bash scripts/check.sh`（`app/src/main` に大文字始まりの関数を一時的に入れて） | 通った。テストの `起動するとアプリ名が表示される` があっても成功した。`app/src/main` に足した `fun BadName(): Int = 1` は「Function name should start with a lowercase letter」で失敗した。戻した |
| V-7 ルートの `.kts` が検査されている | `bash scripts/check.sh`（ルートの `build.gradle.kts`・`settings.gradle.kts` に一時的な違反を入れて） | 通った。どちらも `:ktlintKotlinScriptCheck` で失敗した（`:check` は `:ktlintKotlinScriptCheck` に依存する）。戻した |
| V-8 整形で改行も中身も変わらない | `./gradlew ktlintFormat`（コミットの後） | 通った。`.kt`・`.kts` は `w/crlf` のまま。`git status` は変更なし |
| V-9 `check.ps1` の BOM と CRLF | `git ls-files --eol`・`head -c 3 \| od`・`git ls-files -s` | 通った。a277f4d の時点でも同じ結果だった（`check.ps1` は `i/lf w/crlf` で先頭が `ef bb bf`。`check.sh` は `w/lf`・`100755`） |

- V-1 は今回流し直した（下の表）。83c5a37 の時点では、整形の前は ktlint の違反（末尾のカンマなど6件）で失敗し、`ktlintFormat` の後は通った。`.kt`・`.kts` はすべて `w/crlf` だった

### 今回の結果（再承認の後）
残りの作業（AGENTS.md・`.claude/agents/test-writer.md`・ADR）の後に確かめた。

| 項目 | 実行したコマンド | 結果 |
|---|---|---|
| V-5 (1) | `bash scripts/check.sh -x lint --dry-run` | 通った。終了コード 0。`grep -i lint \| grep -vi ktlint` は空。`:app:testDebugUnitTest` があった |
| V-5 (2) | `bash scripts/check.sh -x lint --rerun-tasks` | 通った。終了コード 0。`:app:testDebugUnitTest` が実行され、1件成功、失敗0件。`:app:lint` は動かなかった |
| V-6 | V-5 (1) と同じ出力を `grep -i ktlint` で探した | 通った。ルートの `:ktlintKotlinScriptCheck` と、`:app:ktlintMainSourceSetCheck`・`:app:ktlintTestSourceSetCheck`・`:app:ktlintKotlinScriptCheck` などがあった |
| V-1 | 先に `git ls-files --eol '*.kt' '*.kts'`。そのあと `bash scripts/check.sh --rerun-tasks` と、引数なしの `bash scripts/check.sh` | 通った。`.kt`・`.kts` の6件はすべて `w/crlf`。どちらも終了コード 0 で `BUILD SUCCESSFUL`。`:app:lint`・ktlint・`:app:testDebugUnitTest`（1件成功、失敗0件）が動いた |

- V-5 (2) と V-1 に `--rerun-tasks` を付けたのは、前の実行の結果が残っていてタスクが `UP-TO-DATE` になり、テストが実行されなかったためである
- HTTP 429 などのダウンロードの失敗は起きなかった

### PC（Windows）での結果
開発者が 2026-12-03 に、PC の作業ツリーで確かめた。
対象はブランチ `feature/T002_ktlint` の 94bb317 である。

#### 「自動テストで確かめられないもの」の2項目
| 計画の項目 | 実行したこと | 結果 |
|---|---|---|
| PC で `check.ps1 -x lint` が通る | `powershell -ExecutionPolicy Bypass -File scripts\check.ps1 -x lint` | 通った。`BUILD SUCCESSFUL`。40 タスクで、すべて `UP-TO-DATE` だった。直前の引数なしの実行と入力が同じためと見られる。引数なしより 9 タスク少ない。テストは実行されていない（すべて `UP-TO-DATE`）。テストが動くことはクラウドの V-5 (2) で確かめた |
| Android Studio で Gradle の同期が通る | Android Studio で開いて同期した | 通った（Android Studio の更新の後）。最初は失敗した。経緯は表の下に書く |

- 同期の最初の失敗：「AGP 9.5.1 に未対応（対応は AGP 9.1.1 まで）」と出た
- 原因は Android Studio の版が古いことである。AGP 9.5.1 は T001 から `main` にあり、T002 とは関係ない
- Android Studio を Rabbit 2（2026.2.2）に更新したら、同期が通った
- 同期のときに、Android Studio が `gradle/gradle-daemon-jvm.properties` を作った。T002 の範囲外なので、コミットしていない

#### PC で重ねて確かめたこと
クラウドで確かめた項目のうち、次のものを PC でも確かめた。

| 対応する項目 | 実行したこと | 結果 |
|---|---|---|
| V-1 の前の改行の確認 | `git ls-files --eol '*.kt' '*.kts'` | 6件すべて `i/lf w/crlf` だった |
| V-1 | `powershell -ExecutionPolicy Bypass -File scripts\check.ps1`（引数なし） | 通った。`BUILD SUCCESSFUL`。49 タスクを実行した。Android lint のレポート（`lint-results-debug.html`・`.sarif`）が出た |
| V-8 (2) | `.\gradlew.bat ktlintFormat` のあと `git status` | 通った。変更なし（working tree clean）。`ktlintFormat` の後の改行（V-8 (1)）は PC では確かめていない（改行の確認は整形の前に行った）。`eol=crlf` のもとでは `git status` は改行の変化を見ないため。V-8 (1) はクラウドで確かめた（「83c5a37 の時点の結果」の V-8） |
| Android Studio の整形とぶつからない（「ktlint の設定」の `android_studio` を選んだ理由） | `Theme.kt` に Reformat Code（Ctrl+Alt+L）をかけたあと `git status` | 通った。同期の前と、更新して同期が通った後の両方で差分なし |
