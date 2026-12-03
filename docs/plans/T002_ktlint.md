# 実装計画 T002：ktlint の導入

- 対象の仕様：`docs/spec.md` の該当なし（開発の土台のタスク。受け入れ条件 F番号はない）
- 対象のタスク：`docs/tasks.md` の T002
- 状態：承認済み
- 承認：2026-12-03（「確認したいこと」は、開発者が推奨案で決めた）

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

## 設計方針

### 全体
- ktlint を Gradle プラグインで入れ、`check` タスクから動くようにする
- これで `check.ps1`・`check.sh`（中身は `gradlew check`）だけで、Android lint・ktlint・単体テストがまとめて動く
- ktlint の規則の設定は、T012 で作られたルートの `.editorconfig` に書き足す
- 選んだプラグインと書式の理由は ADR `docs/adr/T002_ktlint.md` に残す

### プラグインの選び方
| 案 | 版 | 良い点 | 選ぶか |
|---|---|---|---|
| A `org.jlleitschuh.gradle.ktlint`（ktlint-gradle） | 14.2.0 | ktlint 専用で設定が少ない。`ktlintCheck` を `check` に自動でつなぐ。`.editorconfig` を読む | **選ぶ（第一候補）** |
| B `com.diffplug.spotless`（Spotless の ktlint） | 8.12.0 | 対象のファイルを glob で明示できる。Kotlin プラグインの有無に左右されにくい | 予備。A が AGP 9 で動かないときだけ使う |
| C ktlint の CLI を `check.ps1`・`check.sh` から直接呼ぶ | — | Gradle に依存を足さない | 選ばない。CLI の配布物を PC とクラウドの両方に入れる必要がある |

- A を選ぶ。ただし AGP 9 は Kotlin を内蔵していて、`org.jetbrains.kotlin.android` を適用していない
- A は Kotlin プラグインを手がかりにソースを探す。AGP 9 の内蔵 Kotlin でソースを見つけられるかは、実装のときに確かめる（「テスト方針」の V-2）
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
- ルートの `ktlintCheck` が `check` につながることを V-7 で確かめる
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
- ktlint-gradle は `ktlintCheck` を `check` に直接つなぐ。このため `-x lint` でも ktlint は動く
- このままだと、AGENTS.md の説明「単体テストだけ」が正しくなくなる

対応の案は次のとおり。**案 1 を選ぶ。**

| 案 | 内容 | 良い点 | 気になる点 |
|---|---|---|---|
| 1 | 単体テストだけのコマンドを `-x lint -x ktlintCheck` に変える（`check.ps1`・`check.sh` の両方） | 説明「単体テストだけ」が正しいまま残る。テスト担当が仮の実装（`TODO()`）の整形で止まらない | コマンドが少し長くなる |
| 2 | コマンドは変えず、説明を「ktlint と単体テスト（Android lint を除く）」に変える | コマンドが変わらない | 説明の意味が変わる。テスト担当の「新しいテストが失敗する」確認に整形の失敗が混ざる |
| 3 | `ktlintCheck` を `check` から外し、`lint` にぶら下げる | コマンドも説明も変わらない | プラグインの既定の動きを曲げる設定が要り、分かりにくい |

- `-x ktlintCheck` はルートと `app` の両方の `ktlintCheck` を外す（Gradle はタスク名だけの指定を全プロジェクトに当てはめる）。V-5 で確かめる
- 案 1 に合わせて、AGENTS.md の「コマンド」の表（PC と Linux の両方の列）と、`.claude/agents/test-writer.md` の手順 4 のコマンドを直す
- 「コマンド」の表には、整形を自動で直すコマンド（`ktlintFormat`）の行も足す

### 既存のコードの扱い
- 既存の `.kt`・`.kts` が規則に合わないときは、`ktlintFormat` で直す
- 直すのは整形だけで、動きは変えない。直したファイルは報告に一覧で書く

## 変更するファイル
| ファイル | 追加/変更/削除 | 内容 |
|---|---|---|
| `gradle/libs.versions.toml` | 変更 | `[versions]` に `ktlintGradle = "14.2.0"` と `ktlint = "1.8.0"` を足す。`[plugins]` に `ktlint = { id = "org.jlleitschuh.gradle.ktlint", version.ref = "ktlintGradle" }` を足す |
| `build.gradle.kts`（ルート） | 変更 | `alias(libs.plugins.ktlint)` を適用する（`apply false` にしない）。`ktlint { version.set(libs.versions.ktlint) }` で本体の版を固定する。`check` を作るため、`base` を必ず足す |
| `app/build.gradle.kts` | 変更 | `alias(libs.plugins.ktlint)` を適用する。`ktlint { version.set(libs.versions.ktlint) }` で本体の版を固定する。必要なら `filter` で `build/` を除く |
| `.editorconfig` | 変更 | 既存の `[*.{kt,kts}]` の節に2行を足す。`[app/src/test/**/*.kt]` の節を足す。`[*]` とほかの節は変えない |
| `AGENTS.md` | 変更 | 「コマンド」の表：単体テストだけの行を、PC は `check.ps1 -x lint -x ktlintCheck`、Linux は `bash scripts/check.sh -x lint -x ktlintCheck` に直す。lint の行の説明に ktlint を含める。`ktlintFormat` の行を足す（PC：`.\gradlew.bat ktlintFormat`、Linux：`./gradlew ktlintFormat`。どちらも Java 21 と `ANDROID_HOME` が必要）。「コーディング規約」に「整形は ktlint（設定は `.editorconfig`）に従う」を1行足す |
| `.claude/agents/test-writer.md` | 変更 | T013 の後の手順 4 の文面に合わせ、`check.ps1 -x lint` と `bash scripts/check.sh -x lint` を、それぞれ `-x lint -x ktlintCheck` に直す |
| `scripts/check.ps1` | 変更 | 先頭のコメントを「Android lint・ktlint・単体テストをまとめて実行する」に直す。処理は変えない。**BOM 付きの UTF-8・CRLF を保つ**（保存した後に V-9 で確かめる） |
| `scripts/check.sh` | 変更 | 先頭のコメントに「lint と単体テスト」のような説明があれば、`check.ps1` と同じく「Android lint・ktlint・単体テスト」に直す。処理は変えない。LF と実行権限（`100755`）を保つ |
| `docs/cloud-setup.md` | 変更（必要なときだけ） | T013 で作られた書類に `-x lint` だけで「単体テストだけ」と書いた箇所があれば、`-x lint -x ktlintCheck` に直す |
| `docs/adr/T002_ktlint.md` | 追加 | プラグインの選び方・書式（`android_studio`）・例外の決め方・ルートへの適用（`base` を足す）・`-x lint` の扱いを残す。「コードスタイルは `.editorconfig` の `ktlint_code_style` だけで決め、ktlint-gradle の `android` の設定は使わない」と1行書く |
| 既存の `.kt`・`.kts` | 変更（必要なときだけ） | `ktlintFormat` による整形だけ |
| `docs/progress.md` | 変更 | T002 の状態・着手日・計画へのリンクを書く（計画担当は `docs/plans/` 以外を書き換えないため、進行役か次の担当が行う） |

## 依存ライブラリ・DB・権限の変更
- **追加する依存（開発者の承認が必要）**

| 名前 | 種類 | 版 | 理由 |
|---|---|---|---|
| `org.jlleitschuh.gradle.ktlint`（ktlint-gradle） | Gradle プラグイン | 14.2.0 | ktlint を `check` から動かすため |
| `com.pinterest.ktlint:ktlint-cli`（ktlint 本体） | プラグインが取得するツール | 1.8.0 | 規則の版を固定し、環境で結果が変わらないようにするため |

- 版は進行役が調べた最新の安定版である。AGP 9 の内蔵 Kotlin で動くかは、実装のときに V-2 で確かめる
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
- 単体テストだけのコマンドが変わるので、AGENTS.md を読む開発者・AI の手順が変わる。テスト担当の指示も同時に直す
- 初回は ktlint 本体のダウンロードで時間がかかる。ダウンロードに失敗したら、環境の問題として報告する（AGENTS.md「失敗したときの扱い」）
  - ダウンロード（ktlint 本体・プラグイン・Maven Central など）は Gradle の中で行う。失敗すると、`check.sh` でも終了コード 2 ではなく Gradle の終了コード（ふつうは 1）になる
  - `check.sh` の終了コード 2 は、Java 21 か Android SDK が見つからず Gradle を呼ばなかったときだけである（T013）
  - このため、終了コードでは環境の問題とビルドの失敗を見分けられない。Gradle の出力のエラー文（ダウンロードや接続の失敗か）を見て判断し、報告に書く。扱いは T013 の計画の「ネットワークの一時的な失敗」の節に合わせる

## テスト方針
- このタスクには spec.md の受け入れ条件（F番号）がない。このため、F番号付きのテストは書かない
- 代わりに、次の確認項目（V-1〜V-9）で確かめる
- 「`check`」は `powershell -ExecutionPolicy Bypass -File scripts\check.ps1` または `bash scripts/check.sh` のことである。どちらか一方で確かめればよい
- 報告には、項目ごとに実行したコマンド（`check.ps1` と `check.sh` のどちらか）と結果を書く

| 受け入れ条件 | テスト（クラス名・テスト名） | 種類（単体/Robolectric UI） |
|---|---|---|
| 該当なし（F番号なし） | — | — |
| V-1 既存のコード（CRLF）で `check` が通る | 先に `git ls-files --eol '*.kt' '*.kts'` で、すべて `w/crlf` であることを確かめる。`w/lf` があれば、新しく clone したもの（クラウドを含む）で行う。そのうえで `check.ps1` または `check.sh` を引数なしで実行する（既存の `MainActivityTest` も通る）。報告には、どちらの作業ツリーで行ったかを書く | 手で実行（ビルドの確認） |
| V-2 ktlint が実際に `.kt` を検査している | `app/src/main` と `app/src/test` の `.kt` に一時的に違反（例：`import` の並びを崩す、行末の空白）を入れ、`check.ps1` または `check.sh` が ktlint で失敗することを確かめる。確かめたら違反を戻し、コミットしない | 手で実行 |
| V-3 Compose の関数名の例外が効く | 既存の `AppRoot`・`MemoAppTheme`（`@Composable` で大文字始まり）があっても V-1 が通る。報告では、`android_studio` が効いていること（`ktlint_official` だけで有効な規則に当たっていないこと）にも触れる | 手で実行 |
| V-4 日本語のテスト名の例外がテストにだけ効く | 既存の `MainActivityTest.起動するとアプリ名が表示される` があっても V-1 が通る。`app/src/main` に、大文字始まりで `@Composable` でない関数を一時的に作ると失敗する。確かめたら戻す | 手で実行 |
| V-5 `-x lint -x ktlintCheck` で単体テストだけが動く | `check.ps1` または `check.sh` に `-x lint -x ktlintCheck --dry-run` を付けて実行する。出力に `lint`・`ktlint` の名前のタスクがなく（ルート・`app` とも）、`test` のタスクがある。タスク名は大文字と小文字を区別せずに探す（例：`grep -i ktlint`、PowerShell は `Select-String -Pattern ktlint`。`runKtlintCheckOver...` のような名前があるため） | 手で実行 |
| V-6 `-x lint` だけでは ktlint が動く（説明を変える根拠） | `check.ps1` または `check.sh` に `-x lint --dry-run` を付けて実行する。V-5 と同じく大文字と小文字を区別せずに探し、`ktlint` の名前のタスクがある | 手で実行 |
| V-7 ルートの `.kts` が検査されている | V-6 の出力にルートの `:ktlintKotlinScriptCheck` がある。ルートの `build.gradle.kts` と `settings.gradle.kts` に一時的に違反を入れると、それぞれ `check` が失敗する。確かめたら戻す | 手で実行 |
| V-8 整形で改行も中身も変わらない | V-1 と同じ作業ツリー（`.kt`・`.kts` が `w/crlf`）で、コミットした後に `ktlintFormat`（PC は `.\gradlew.bat ktlintFormat`、Linux は `./gradlew ktlintFormat`）を実行する。(1) 改行：`git ls-files --eol '*.kt' '*.kts'` がすべて `w/crlf` のまま（`eol=crlf` のもとでは `git diff` は改行の違いを見ないため、これで確かめる）。(2) 中身：`git status` が「変更なし」で、`git diff` が空 | 手で実行 |
| V-9 `check.ps1` の BOM と CRLF が保たれている | `git ls-files --eol scripts/check.ps1` が `i/lf w/crlf`。T012 の V-4 と同じコマンドで BOM を確かめる：先頭の3バイトが `ef bb bf`（Bash：`head -c 3 scripts/check.ps1 \| od -An -tx1`、PowerShell：`[IO.File]::ReadAllBytes("<絶対パス>")[0..2]` が `239 187 191`）。Bash では `git ls-files \| xargs file \| grep -i bom` に出るのが `scripts/check.ps1` だけ。`check.sh` は `git ls-files --eol` が `w/lf`、`git ls-files -s` が `100755` のまま | 手で実行 |

- テスト担当の手順（新しいテストが失敗することを確かめる）は、このタスクでは当てはまらない。確認したいこと 2 を参照
- 自動テストで確かめられないもの：Android Studio で開き、Gradle の同期が通ることを開発者が確かめる（任意）

## 確認したいこと
1. TODO（要確認）書式を `android_studio` にしてよいか（代わりは `ktlint_official`）
2. TODO（要確認）このタスクではテスト担当の手順を飛ばし、実装担当が V-1〜V-9 を確かめる形でよいか（T012・T013 と同じ扱い）
3. TODO（要確認）`-x lint` の扱いを案 1（コマンドを `-x lint -x ktlintCheck` に変える）にしてよいか。tasks.md の T002 には「説明が変わらないか確かめる」とある。案 1 は説明をそのままにしてコマンドを変える。案 2 はコマンドをそのままにして説明を変える
4. TODO（要確認）この計画は `AGENTS.md`・`.claude/agents/test-writer.md`・`scripts/check.ps1` と `scripts/check.sh` のコメント・（必要なら）`docs/cloud-setup.md` を変える。実装担当がこれらを変えてよいか
5. TODO（要確認）ルートの `build.gradle.kts` にも ktlint を適用し、ルートの `.kts` を検査対象に入れてよいか。今のルートには `check` がないため、`base` プラグイン（Gradle 組み込み）を必ず足す
