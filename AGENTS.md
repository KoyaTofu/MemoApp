# AGENTS.md — MemoApp の AI 共通指示書

## プロジェクト概要
- 自分専用の Android メモアプリ。旧アプリ SinMemo の作り直し
- 目的は2つ：要件定義から設計・テスト・製造までの AI 開発フローを一から試すことと、コードの質を上げること
- SinMemo のコード・書類は参照しない（作り直しのため。必要な知識は `docs/` に書く）
- 仕様は [docs/requirements/spec.md](docs/requirements/spec.md)、用語は [docs/glossary.md](docs/glossary.md)、安全のルールは [docs/security.md](docs/security.md)

## 技術スタック
- Kotlin / Jetpack Compose + Material3（XML レイアウトは使わない）
- 保存：Room（端末内のみ。通信・クラウド・広告・解析 SDK は入れない）
- 画面遷移：Navigation Compose、状態：ViewModel + StateFlow
- DI：手書き（Hilt・Koin は使わない → 依存は `Application` で組み立てて渡す）
- minSdk 29（手元の端末が Android 10）/ compileSdk・targetSdk 37
- ライブラリの版は `gradle/libs.versions.toml` だけで管理する（build.gradle.kts に版を直書きしない）
- 選定の理由は [docs/adr/T001_tech-stack.md](docs/adr/T001_tech-stack.md)

## コマンド
| 目的 | PC（Windows / PowerShell） | Linux・クラウド（bash） |
|---|---|---|
| Android lint＋ktlint＋単体テスト（完了報告の前に必ず実行） | `powershell -ExecutionPolicy Bypass -File scripts\check.ps1` | `bash scripts/check.sh` |
| ktlint＋単体テスト（Android lint を除く） | `powershell -ExecutionPolicy Bypass -File scripts\check.ps1 -x lint` | `bash scripts/check.sh -x lint` |
| デバッグビルド | `.\gradlew.bat assembleDebug`（`ANDROID_HOME` が必要） | `./gradlew assembleDebug`（`ANDROID_HOME` が必要） |
| 整形を自動で直す（ktlint） | `.\gradlew.bat ktlintFormat`（Java 21 と `ANDROID_HOME` が必要） | `./gradlew ktlintFormat`（Java 21 と `ANDROID_HOME` が必要） |

- この書類と `.claude/agents/` で `scripts\check.ps1` と書いたところは、Linux では `bash scripts/check.sh` に読み替える（引数も同じ）
- Linux では `scripts/check.sh` が Java 21 と `ANDROID_HOME` を自動で決める。SDK の入れ方は [docs/cloud-setup.md](docs/cloud-setup.md)
- テストは Robolectric で PC 上で動く（実機・エミュレーター不要）。Robolectric は SDK 36 で動かすため Java 21 が必要。`scripts\check.ps1` が Android Studio 同梱の Java 21（JBR）と SDK の場所を自動で設定する
- `gradlew` を直接使うときは `JAVA_HOME` を Java 21 に、`ANDROID_HOME` を `%LOCALAPPDATA%\Android\Sdk` にする（PC の既定は Java 17 で、`ANDROID_HOME` は未設定）
- 初回は Robolectric の SDK のダウンロードで10分以上かかる。長いコマンドはバックグラウンドで実行する

## ディレクトリ構成
`app/src/main/java/com/example/memoapp/` の下（理由は [docs/adr/T001_layering.md](docs/adr/T001_layering.md)）：

```
domain/          業務ルール。android.* と androidx.* を import しない
  Memo.kt          Memo・MemoBody（空の本文を作れない値クラス）・見出しの取り出しなどのルール
  MemoRepository.kt  保存先のインターフェース（Room を知らない）
data/            保存の実装。domain のインターフェースを実装する
  local/           Room の Entity・DAO・Database
  RoomMemoRepository.kt
ui/
  theme/           Compose のテーマ
  memolist/        一覧画面の Route・Screen・ViewModel・UiState
  memoedit/        編集画面（作成と編集を兼ねる）
  navigation/      画面遷移
MemoApplication.kt  依存を組み立てる（手書きの DI）
```

- 依存の向きは `ui → domain ← data`。`ui` から `data` を直接使わない → `MemoRepository` を通す
- 業務ルール（空のメモの判定、見出しなど）は ViewModel や Composable に書かない → `domain/` に書く
- テストは `app/src/test/` の下の、テスト対象と同じパッケージに置く。`domain/` のテストは素の JUnit で書く（Robolectric を使わない）

書類は `docs/` の下に、工程ごとに分けて置く：

| フォルダー | 置くもの | 名前 |
|---|---|---|
| `docs/requirements/` | 仕様（`spec.md`）・概念設計・ユーザーシナリオ | `spec.md`・`concept.md`・`scenarios.md` |
| `docs/design/` | 画面設計・モックアップ・機能ごとの設計書（基本設計・詳細設計・単体テスト設計） | `screens.md`・`mockups/<画面>.svg`・`<F番号>_<名前>.md`（例：`F1_memo-list.md`）・ひな形 `_template.md` |
| `docs/test-design/` | シナリオテスト設計・結合テスト設計 | `scenario-test.md`・`integration-test.md` |
| `docs/plans/` | 土台・環境整備・書類の工程のタスクの計画 | `<T番号>_<名前>.md` |
| `docs/adr/` | 設計判断 | `<T番号>_<名前>.md` |

- 1つしかない書類（`spec.md`・`screens.md` など）は、名前に番号を付けない
- 単体テスト設計は、機能の設計書の中の1節（「単体テスト設計」）にする。`docs/test-design/` には置かない
- 機能の設計書の名前には、T番号ではなく機能の F番号を付ける（設計書は機能を説明する書類で、F番号は仕様とテストのコメントと同じ番号のため）。T番号との結び付きは、設計書の冒頭の「対象のタスク」の行で保つ

## コーディング規約
- 単一方向データフロー：ViewModel は画面の状態を1つの `UiState`（data class）にまとめて `StateFlow` で公開し、利用者の操作は ViewModel の関数（`onSaveClick()` など）で受け取る。Composable から状態を直接書き換えない
- Composable 側では `collectAsStateWithLifecycle()` で集める（`collectAsState()` は使わない）
- Composable は状態を受け取るだけの「Screen」と、ViewModel につなぐ「Route」に分ける（状態の引き上げ）→ Screen を ViewModel なしでテスト・プレビューできるようにする
- 新しく作る Screen・UI 部品には `@Preview` を付ける
- 画面の文字列は `res/values/strings.xml` に書く（コードに日本語を直書きしない）
- テスト名は日本語で「〇〇すると△△になる」と書く。受け入れ条件を確かめるテストには、仕様（`docs/requirements/spec.md`）の番号をコメントで付ける（例：`// F2-3`）。番号で検索するときは、機能ごとなら `F1-`（ハイフンまで含めて `F11-` に当たらないようにする）、1件なら `F1-1\b`（末尾を区切って `F1-10` に当たらないようにする）と書く。`F1` だけで検索しない
- 整形は ktlint（設定は `.editorconfig`）に従う。理由は [docs/adr/T002_ktlint.md](docs/adr/T002_ktlint.md)
- 本番コードに `!!` を使わない → `?:` や `requireNotNull` で理由を書く
- 文字コードは UTF-8、作業ツリーの改行は CRLF（`.editorconfig`・`.gitattributes` に従う）。`gradlew`・`*.sh` は LF、`*.ps1` は BOM 付き。`*.ps1` を書き換えたら BOM が残っているか確かめる（理由は [docs/adr/T012_encoding.md](docs/adr/T012_encoding.md)）

## 作業の進め方（必ず守る）
工程は、要件定義 → シナリオテスト設計 → 画面設計 → 結合テスト設計 → 土台の製造 → 機能実装 → テスト実施 の順に進める（[docs/tasks.md](docs/tasks.md) の区分の順）。
1つのタスク（[docs/tasks.md](docs/tasks.md) の1行）を、タスクの種類ごとに下の表の順に担当を替えて進める。担当の詳しい指示は `.claude/agents/` にある（Claude 以外の AI も同じ分担で動く）。
進行役は、担当を順に呼び出して作業を渡す役である。Claude ではメインのセッションが行う（詳しくは [docs/glossary.md](docs/glossary.md)）。

### 土台・環境整備のタスク
| 順 | 担当 | やること | 次に進む条件 |
|---|---|---|---|
| 1 | 進行役 | `main` から作業ブランチ `feature/<計画と同じ名前>` を作る | — |
| 2 | 計画担当（planner） | 仕様（`docs/requirements/spec.md`）を読んで計画を書く。コードは書かない | — |
| 3 | レビュー担当（reviewer） | 計画をレビューし、文章を整える | 指摘が解決した |
| 4 | **開発者** | 計画を承認する | 計画の「状態」が「承認済み」で、「承認」欄に日付が入っている |
| 5 | テスト担当（test-writer） | 受け入れ条件のテストを実装より先に書く | コンパイルが通り、新しいテストが失敗する |
| 6 | 実装担当（implementer） | テストが通るように本番コードを書き、作業ブランチにコミットする | `scripts\check.ps1` が通る |
| 7 | レビュー担当（reviewer） | コードの差分をレビューし、文章を整える | 指摘が解決した |
| 8 | 実装担当 | レビュー担当が直した文章を含めて `scripts\check.ps1` を流し直す。`docs/progress.md` でタスクを「完了」にしてコミットして push し、PR を作る | — |
| 9 | **開発者** | PR をレビューしてスカッシュマージする | — |

- 土台の計画は、画面設計（T011）と結合テスト設計（T017）を読んでから書く
- 計画のコミットと push は、進行役が区切りのよいところで行う

### 機能実装のタスク（枝番）
1つの機能を3つの枝番（-1 設計・-2 単体テスト設計とテストのコード・-3 製造）に分け、枝番ごとに開発者が承認する。作業ブランチと PR は、機能ごとに1つ（3つの枝番で共有する）。

| 順 | 枝番 | 担当 | やること | 次に進む条件 |
|---|---|---|---|---|
| 1 | -1 | 進行役 | `main` から作業ブランチ `feature/<機能の T番号>_<設計書の名前の部分>` を作る | — |
| 2 | -1 | 計画担当 | `docs/design/_template.md` をコピーして設計書を作り、基本設計・詳細設計を書く。コードは書かない | — |
| 3 | -1 | レビュー担当 | 設計書をレビューし、文章を整える | 指摘が解決した |
| 4 | -1 | **開発者** | 設計を承認する | 設計書の「承認の記録」に -1 の日付が入っている |
| 5 | -2 | テスト担当 | 設計書の「単体テスト設計」を書き、失敗するテストを書く。コミットして push する | コンパイルが通り、新しいテストが失敗する |
| 6 | -2 | レビュー担当 | 単体テスト設計とテストのコードをレビューする | 指摘が解決した |
| 7 | -2 | **開発者** | 単体テスト設計とテストを承認する | 「承認の記録」に -2 の日付が入っている |
| 8 | -3 | 実装担当 | テストが通るように本番コードを書き、コミットして push する | `scripts\check.ps1` が通る |
| 9 | -3 | レビュー担当 | コードの差分をレビューし、文章を整える | 指摘が解決した |
| 10 | -3 | **開発者** | 製造を承認する | 「承認の記録」に -3 の日付が入っている |
| 11 | -3 | 実装担当 | `scripts\check.ps1` を流し直す。`docs/progress.md` で機能の3つの枝番を「完了」にしてコミットして push し、PR を作る | — |
| 12 | — | **開発者** | PR をレビューしてスカッシュマージする | — |

- 設計書は -2・-3 の途中でも直してよい。直したら設計書の「変更の記録」に書き、その枝番の承認のときに変えた箇所を添える
- 前の枝番の承認が済むまで、次の枝番を始めない
- 承認の後に設計書を直す必要が出たら、承認を取り直す（その枝番の承認で、変えた箇所を添える）
- セーブポイントのコミットは、各担当が区切りのよいところで行う。-1 は計画担当がコマンドを実行しないので、進行役が行う
- コミットのメッセージは `T006-2: …` のように枝番で始める

### 書類の工程のタスク（要件定義・シナリオテスト設計・画面設計・結合テスト設計）
書類の工程でも計画を書き、計画と成果物（その工程で作る書類）をそれぞれ開発者が承認する。

| 順 | 担当 | やること | 次に進む条件 |
|---|---|---|---|
| 1 | 進行役 | `main` から作業ブランチ `feature/<計画と同じ名前>` を作る | — |
| 2 | 計画担当 | `docs/plans/_template.md` をコピーして計画を書く。成果物はまだ書かない | — |
| 3 | レビュー担当 | 計画をレビューし、文章を整える | 指摘が解決した |
| 4 | **開発者** | 計画を承認する | 計画の「状態」が「承認済み」で、「承認」欄に日付が入っている |
| 5 | 計画担当 | 計画のとおりに成果物を書く。コードは書かない | — |
| 6 | レビュー担当 | 成果物をレビューし、文章を整える | 指摘が解決した |
| 7 | **開発者** | 成果物を承認する | 成果物の冒頭の「承認」欄に日付が入っている |
| 8 | 実装担当 | `scripts\check.ps1` を流す。`docs/progress.md` でタスクを「完了」にしてコミットして push し、PR を作る | — |
| 9 | **開発者** | PR をレビューしてスカッシュマージする | — |

- 計画の「テスト方針」には、成果物の確かめ方を確認項目（V-1 など）で書く（例：spec.md の F番号がすべてユーザーシナリオのどこかで扱われている）
- 成果物の冒頭に「状態」と「承認」の欄を置く
- 計画担当の作業（計画・成果物）のコミットと push は、進行役が区切りのよいところで行う
- 承認の後に計画や成果物を直す必要が出たら、承認を取り直す（変えた箇所を添える）

### どのタスクにも共通の決まり
- 計画（機能実装では前の枝番）が承認されるまで、次の作業を始めない
- 担当は自分の範囲だけを行い、終わったら次の担当に渡す。範囲外の問題を見つけたら直さずに報告する
- レビューで指摘があれば、計画・設計書・成果物は計画担当に、テストのコード（-2）はテスト担当に、コードは実装担当に戻して直させ、レビュー担当がもう一度確かめる。2往復しても解決しなければ開発者に相談する
- タスクの状態が変わったら、変えた担当が [docs/progress.md](docs/progress.md) の WBS の表を書き換える。進行役が書く場合は、`docs/progress.md` の「書き方」のとおりにする
- 「完了」は PR の中で付ける。PR を作る実装担当が、PR を作る直前のコミットで付ける（詳しくは `docs/progress.md` の「書き方」）
- 仕様（`docs/requirements/spec.md`）を変えるのは開発者だけ。AI は変更の案を出す
- 要件定義のほかの書類（`docs/requirements/` の下の spec.md 以外）は、AI が案を書き、開発者の承認で確定する。確定した後の変更も開発者が決める
- 迷ったら推測で進めず質問する。分からない点は `TODO（要確認）` と書いて残す
- 設計判断をしたら [docs/adr/_template.md](docs/adr/_template.md) をコピーして ADR を足す
- 秘密情報と、push・削除など元に戻しにくい操作は [docs/security.md](docs/security.md) に従う

## 名前の付け方
| もの | 形 | 例 |
|---|---|---|
| 計画 | `docs/plans/<T番号>_<名前>.md`（[ひな形](docs/plans/_template.md)をコピー） | `docs/plans/T003_domain-model.md` |
| 作業ブランチ | `feature/<計画と同じ名前>` | `feature/T003_domain-model` |
| ADR | `docs/adr/<判断したタスクのT番号>_<名前>.md` | `docs/adr/T006_date-format.md` |
| 枝番の T番号 | `<T番号>-<1〜3>` | `T006-1` |
| 機能の設計書 | `docs/design/<F番号>_<名前>.md`（ひな形 `docs/design/_template.md` をコピー）。タイトルは `設計書 <F番号>：（機能の名前）` | `docs/design/F1_memo-list.md` |
| 機能の作業ブランチ | `feature/<機能の T番号>_<設計書の名前の部分>`（3つの枝番で共有する） | `feature/T006_memo-list` |
| 枝番のコミット | メッセージを枝番で始める | `T006-2: 一覧の単体テストを書く` |

- T番号は3桁（`T001`）にし、ファイル名が番号順に並ぶようにする。名前は英小文字とハイフン
- 日付と連番は入れない（日付は計画の「承認」欄と git の履歴で分かる。連番は並行するブランチでぶつかる）
- 書類の工程の計画と作業ブランチは、「計画」「作業ブランチ」の行のとおりにする（例：`docs/plans/T015_requirements.md`・`feature/T015_requirements`）
- 枝番ごとの計画ファイル・ブランチは作らない

## 文章の書き方（書類・コメント・画面の文言）
- 用語は `docs/glossary.md` に合わせる
- 1文は短く（目安60字以内）。1つの文に1つのことを書く
- 見出しは階層を飛ばさない（`##` の次は `###`）。並べて比べるものは表にする
- コマンド・パス・コード上の名前は `` ` `` で囲む
- 誤字や不自然な文、レイアウトの崩れは、レビュー担当が意味を変えない範囲で直す（開発者が指摘しなくてよい）

## 失敗したときの扱い
`scripts\check.ps1` が失敗したら、「直すために何を変えるか」で次のどちらかに分ける。
ただし、機能実装の -2（テスト担当）で新しいテストが失敗するのは正しい状態である（まだ製造していないため）。

**自分で直してよい（最大3回。3回で通らなければ止めて報告する）**
- コンパイルエラー、lint エラー
- テストの失敗のうち、今回の作業で書いた本番コードを直せば通るもの

**直さずに報告する**（失敗したテスト名、原因の見立て、直し方の案を添える）
- 既存のテストの期待値を変える・テストを消す必要があるもの。特に仕様（`docs/requirements/spec.md`）の番号（`// F2-3` など）が付いたテストは仕様そのものなので、変えるのは仕様の変更になる
- 今回の作業と関係ない機能のテストが落ちたもの
- 環境の問題（Java・SDK・Gradle・ダウンロード）。ビルド設定や環境変数を変えて回避しない
  - 例：`scripts/check.sh` の終了コード 2（Java 21 か Android SDK が見つからず、Gradle を呼ばなかった）
  - 例：Maven Central の一時的な HTTP 429。数分おいて1回だけ流し直してよい。流し直しは「自分で直してよい（最大3回）」の回数に数えない。それでも失敗したら報告する

## git と PR
| 決まり | 内容 |
|---|---|
| ブランチと PR の単位 | 機能実装は機能ごとに1つ（3つの枝番で共有する）。ほかはタスクごとに1つ |
| 作業ブランチの作成 | すべてのタスクで、計画（機能実装では設計書）を書き始める前に、進行役が `main` から作る |
| push | 作業ブランチへの push はいつでもよい（セーブポイント）。push の前に、差分に個人情報がないか確かめる（公開リポジトリのため） |
| PR の作成 | `scripts\check.ps1` が通り、レビュー担当の確認が終わった後。機能実装では -3 の開発者の承認の後、書類の工程では成果物の開発者の承認の後。下書きの PR は作らない |
| マージ | すべての PR を開発者がスカッシュマージする |
| 「完了」の記録 | PR を作る実装担当が、PR を作る直前のコミットで付ける（WBS の状態と完了日・「完了の記録」・`tasks.md` のチェック）。作業と同時に `main` に入る。PR に直しが入ったら同じ PR の中で直す |
| 計画担当の作業のコミット・push | すべてのタスクで、進行役が作業ブランチにコミットして push する |
| テスト担当のコミット | 機能実装の -2 では、失敗するテストをコミットして push する。スカッシュマージなので、`main` には失敗の途中が残らない。土台ではコミットしない（実装担当が通してからまとめて行う） |

- `main` に直接コミットしない → 作業ブランチにコミットして PR を作る
- マージ・`main` への push・force push は開発者がする。push と PR を作ってよい条件は [docs/security.md](docs/security.md) にある
- 機能実装の PR の説明には、3つの枝番のコミットと、設計書を -2・-3 で変えた箇所を書く

## 禁止事項（代わりのやり方）
- 仕様にない機能を足す → 必要だと思ったら提案して、仕様（`docs/requirements/spec.md`）の更新から始める
- テストを消す・`@Ignore` で通す → 失敗の原因を直す。直せないなら報告する
- 失敗を握りつぶす `catch (e: Exception) {}` → 画面にエラーを出すか、呼び出し元に返す
- `GlobalScope` を使う → `viewModelScope` を使う
- `allowMainThreadQueries()` を使う → DAO を `suspend` か `Flow` にする
