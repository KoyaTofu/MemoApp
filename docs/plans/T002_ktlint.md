# 実装計画 T002：ktlint の導入

- 対象の仕様：`docs/spec.md` に該当なし（開発の土台のタスクのため、受け入れ条件の F番号はない）
- 対象のタスク：`docs/tasks.md` の T002
- 状態：承認待ち
- 承認：（承認した日付を書く）

## 設計方針

### 全体
- ktlint を Gradle プラグインで入れ、`check` タスクから動くようにする
- これで `scripts\check.ps1`（中身は `gradlew check`）だけで、Android lint・ktlint・単体テストがまとめて動く
- ktlint の規則の設定は、ルートの `.editorconfig` に書く
  - `.editorconfig` は別の作業（文字コード・改行コードの統一）で先に作られる前提にする
  - この計画では、そこに ktlint 用の節を足すだけにする
- 選んだプラグインと書式の理由は ADR `docs/adr/T002_ktlint.md` に残す

### プラグインの選び方
| 案 | 良い点 | 選ぶか |
|---|---|---|
| A `org.jlleitschuh.gradle.ktlint`（ktlint-gradle） | ktlint 専用で設定が少ない。`ktlintCheck` を `check` に自動でつなぐ。`.editorconfig` を読む | **選ぶ（第一候補）** |
| B `com.diffplug.spotless`（Spotless の ktlint） | 対象のファイルを glob で明示できる。Kotlin プラグインの有無に左右されにくい | 予備。A が AGP 9 で動かないときだけ使う |
| C ktlint の CLI を `check.ps1` から直接呼ぶ | Gradle に依存を足さない | 選ばない。CLI の配布物を PC に入れる必要があり、Android Studio・Linux 環境と手順がずれる |

- A を選ぶ。ただし AGP 9 は Kotlin を内蔵していて、`org.jetbrains.kotlin.android` を適用していない
- A は Kotlin プラグインを手がかりにソースを探すため、AGP 9 の内蔵 Kotlin でソースを見つけられるか分からない（確認したいこと 1）
- 実装担当は、わざと違反を入れたファイルで ktlint が失敗することを必ず確かめる（「テスト方針」の V-2）
- A で `.kt` を検査できなければ、実装を止めて報告する。B に替えるのは依存の変更なので、計画を直して承認を取り直す

### ktlint の設定（`.editorconfig` に足す内容）
`[*.{kt,kts}]` の節に次を書く。

| 設定 | 値 | 理由 |
|---|---|---|
| `ktlint_code_style` | `android_studio` | Android の Kotlin スタイルガイドに沿う。Android Studio の自動整形とぶつかりにくい |
| `ktlint_function_naming_ignore_when_annotated_with` | `Composable` | Compose の関数名は大文字で始める（`AppRoot`・`MemoAppTheme`）。この例外がないと `function-naming` 規則で失敗する |

テストのソースには、別の節を足す。

| 節 | 設定 | 理由 |
|---|---|---|
| `[app/src/test/**/*.kt]` | `ktlint_standard_function-naming = disabled` | テスト名を日本語で書く（例：`起動するとアプリ名が表示される`）。`function-naming` は英小文字始まりを求めるため、テストでは止める |

- テストで止めるのは `function-naming` だけにする。ほかの規則はテストにも効かせる
- `ktlint_official` を選ばない理由：規則が厳しく、Android Studio の既定の整形と食い違う箇所が増えるため
- 日本語のテスト名の行が長くなり `max-line-length` に当たるかもしれない。当たったら、規則を止めずにテスト名を短くするか改行で直す。直せないときは報告する

### `-x lint` で ktlint が止まるか
- 止まらない。`-x lint` は Android lint の `lint` タスク（と、それにだけ必要なタスク）を外すだけである
- ktlint-gradle は `ktlintCheck` を `check` に直接つなぐ。このため `check.ps1 -x lint` でも ktlint は動く
- このままだと、AGENTS.md の説明「単体テストだけ」が正しくなくなる

対応の案は次のとおり。**案 1 を選ぶ。**

| 案 | 内容 | 良い点 | 気になる点 |
|---|---|---|---|
| 1 | 単体テストだけのコマンドを `check.ps1 -x lint -x ktlintCheck` に変える | 説明「単体テストだけ」が正しいまま残る。テスト担当が仮の実装（`TODO()`）の整形で止まらない | コマンドが少し長くなる |
| 2 | コマンドは変えず、説明を「ktlint と単体テスト（Android lint を除く）」に変える | コマンドが変わらない | 説明の意味が変わる。テスト担当の「新しいテストが失敗する」確認に整形の失敗が混ざる |
| 3 | `ktlintCheck` を `check` から外し、`lint` にぶら下げる | コマンドも説明も変わらない | プラグインの既定の動きを曲げる設定が要り、分かりにくい |

- 案 1 に合わせて、AGENTS.md の「コマンド」の表と、`.claude/agents/test-writer.md` の手順 4 のコマンドを直す
- 「コマンド」の表には、整形を自動で直すコマンド（`ktlintFormat`）の行も足す
- 並行して作る `scripts/check.sh` にも同じ説明を当てはめる（`-x lint -x ktlintCheck` で単体テストだけになる）。表の書き方は、そちらの作業と合わせる

### 検査の範囲
- `app/src/main`・`app/src/test` の `.kt` と、`*.gradle.kts`（ルート・`app`・`settings`）を検査する
- `build/` の下の生成コードは検査しない（プラグインの既定で外れることを確かめる。外れなければ `filter` で除く）

### 既存のコードの扱い
- 既存の `.kt`・`.kts` が規則に合わないときは、`ktlintFormat` で直す
- 直すのは整形だけで、動きは変えない。直したファイルは報告に一覧で書く

## 変更するファイル
| ファイル | 追加/変更/削除 | 内容 |
|---|---|---|
| `gradle/libs.versions.toml` | 変更 | `[versions]` に `ktlintGradle`（プラグインの版）と `ktlint`（ktlint 本体の版）を足す。`[plugins]` に `ktlint = { id = "org.jlleitschuh.gradle.ktlint", version.ref = "ktlintGradle" }` を足す |
| `build.gradle.kts`（ルート） | 変更 | `alias(libs.plugins.ktlint) apply false` を足す |
| `app/build.gradle.kts` | 変更 | `alias(libs.plugins.ktlint)` を適用する。`ktlint { version.set(libs.versions.ktlint) }` で本体の版を固定する。必要なら `filter` で `build/` を除く |
| `.editorconfig` | 変更 | 「ktlint の設定」の2つの節を足す（別の作業で作られたファイルに追記する） |
| `AGENTS.md` | 変更 | 「コマンド」の表：単体テストだけの行を `check.ps1 -x lint -x ktlintCheck` に直す。lint の行の説明に ktlint を含める。`ktlintFormat` の行を足す。「コーディング規約」に「整形は ktlint（設定は `.editorconfig`）に従う」を1行足す |
| `.claude/agents/test-writer.md` | 変更 | 手順 4 のコマンドを `scripts\check.ps1 -x lint -x ktlintCheck` に直す |
| `scripts/check.ps1` | 変更 | 先頭のコメントを「Android lint・ktlint・単体テストをまとめて実行する」に直す。処理は変えない |
| `docs/adr/T002_ktlint.md` | 追加 | プラグインの選び方・書式（`android_studio`）・例外の決め方・`-x lint` の扱いを残す |
| `app/src/main/java/com/example/memoapp/*.kt` ほか既存の `.kt`・`.kts` | 変更（必要なときだけ） | `ktlintFormat` による整形だけ |
| `docs/progress.md` | 変更 | T002 の状態・着手日・計画へのリンクを書く（計画担当は `docs/plans/` 以外を書き換えないため、進行役か次の担当が行う） |

## 依存ライブラリ・DB・権限の変更
- **追加する依存（人の承認が必要）**

| 名前 | 種類 | 版の候補 | 理由 |
|---|---|---|---|
| `org.jlleitschuh.gradle.ktlint`（ktlint-gradle） | Gradle プラグイン | TODO（要確認）。最新の安定版（13 系以降）を使う。AGP 9 の内蔵 Kotlin に対応した版であること | ktlint を `check` から動かすため |
| `com.pinterest.ktlint`（ktlint 本体） | プラグインが取得するツール | TODO（要確認）。プラグインの対応する最新の安定版（1.x 系）を使う | 規則の版を固定し、環境で結果が変わらないようにするため |

- アプリに入る依存（`implementation`）は増えない。ビルドのときだけ使う
- 予備の案 B（Spotless）に替えるときは、別に承認を取る
- DB スキーマの変更：なし
- `AndroidManifest.xml` の権限の変更：なし

## リスク
- AGP 9 の内蔵 Kotlin で ktlint-gradle がソースを見つけられず、何も検査しないまま「成功」になる。V-2 で必ず確かめる
- `.editorconfig` を作る別の作業とぶつかる。こちらは節を足すだけにし、先に向こうがマージされてから作業ブランチを作る
- 既存のコードの整形で差分が出る。整形だけで動きは変えないが、差分が大きければ報告する
- `-x lint` の説明を変えるので、AGENTS.md を読む人・AI の手順が変わる。テスト担当の指示も同時に直す
- 初回は ktlint 本体のダウンロードで時間がかかる。失敗したら環境の問題として報告する（AGENTS.md「失敗したときの扱い」）

## テスト方針
- このタスクには spec.md の受け入れ条件（F番号）がない。このため、F番号付きのテストは書かない
- 代わりに、次の確認項目（V-1〜V-6）で確かめる。確かめ方は「`scripts\check.ps1` などを実行し、結果を報告に書く」

| 受け入れ条件 | テスト（クラス名・テスト名） | 種類（単体/Robolectric UI） |
|---|---|---|
| 該当なし（F番号なし） | — | — |
| V-1 既存のコードで `scripts\check.ps1` が通る | `scripts\check.ps1` を実行する（既存の `MainActivityTest` も通る） | 手で実行（ビルドの確認） |
| V-2 ktlint が実際に `.kt` を検査している | 一時的に違反（例：`import` の並びを崩す、行末の空白）を入れたファイルで `check.ps1` が失敗することを確かめる。確かめたら違反を戻し、コミットしない | 手で実行 |
| V-3 Compose の関数名の例外が効く | 既存の `AppRoot`・`MemoAppTheme`（`@Composable` で大文字始まり）があっても V-1 が通る | 手で実行 |
| V-4 日本語のテスト名の例外が効く | 既存の `MainActivityTest.起動するとアプリ名が表示される` があっても V-1 が通る。`app/src/main` で大文字始まりの `@Composable` でない関数を一時的に作ると失敗する（例外がテストにだけ効いている） | 手で実行 |
| V-5 `-x lint -x ktlintCheck` で単体テストだけが動く | `check.ps1 -x lint -x ktlintCheck --dry-run` の出力に `lint`・`ktlint` の名前のタスクがなく、`test` のタスクがある | 手で実行 |
| V-6 `-x lint` だけでは ktlint が動く（説明を変える根拠） | `check.ps1 -x lint --dry-run` の出力に `ktlint` の名前のタスクがある | 手で実行 |

- テスト担当の手順（新しいテストが失敗することを確かめる）は、このタスクでは当てはまらない。確認したいこと 4 を参照
- 自動テストで確かめられないもの：Android Studio で開き、Gradle の同期が通ることを人が確かめる（任意）

## 確認したいこと
1. TODO（要確認）ktlint-gradle の版。AGP 9（内蔵 Kotlin）で `.kt` を検査できる版があるか。計画担当はコマンドを実行できず、版を確かめられない。実装担当が公式の配布元（Gradle Plugin Portal）で最新の安定版を確かめ、承認の前に版を決めたい
2. TODO（要確認）ktlint 本体の版（1.x 系の最新の安定版）。1 と合わせて決めたい
3. TODO（要確認）書式を `android_studio` にしてよいか（代わりは `ktlint_official`）
4. TODO（要確認）このタスクではテスト担当の手順を飛ばし、実装担当が V-1〜V-6 を確かめる形でよいか
5. TODO（要確認）`-x lint` の扱いを案 1（コマンドを `-x lint -x ktlintCheck` に変える）にしてよいか。tasks.md の T002 は「説明が変わらないか確かめる」とある。案 1 は説明を保ちコマンドを変える。案 2 はコマンドを保ち説明を変える
6. TODO（要確認）この計画は `AGENTS.md`・`.claude/agents/test-writer.md`・`scripts/check.ps1` のコメントを変える。実装担当がこれらを変えてよいか
7. TODO（要確認）並行の作業（`.editorconfig`・`scripts/check.sh`）のマージを待ってから T002 の作業ブランチを作る、という順番でよいか
