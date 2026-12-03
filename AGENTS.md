# AGENTS.md — MemoApp の AI 共通指示書

## プロジェクト概要
- 自分専用の Android メモアプリ。旧アプリ SinMemo の作り直し
- 目的は2つ：「仕様→計画→承認→実装」の AI 開発フローを一から試すことと、コードの質を上げること
- SinMemo のコード・書類は参照しない（作り直しのため。必要な知識は `docs/` に書く）
- 仕様は [docs/spec.md](docs/spec.md)、用語は [docs/glossary.md](docs/glossary.md)、安全のルールは [docs/security.md](docs/security.md)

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

## コーディング規約
- 単一方向データフロー：ViewModel は画面の状態を1つの `UiState`（data class）にまとめて `StateFlow` で公開し、利用者の操作は ViewModel の関数（`onSaveClick()` など）で受け取る。Composable から状態を直接書き換えない
- Composable 側では `collectAsStateWithLifecycle()` で集める（`collectAsState()` は使わない）
- Composable は状態を受け取るだけの「Screen」と、ViewModel につなぐ「Route」に分ける（状態の引き上げ）→ Screen を ViewModel なしでテスト・プレビューできるようにする
- 新しく作る Screen・UI 部品には `@Preview` を付ける
- 画面の文字列は `res/values/strings.xml` に書く（コードに日本語を直書きしない）
- テスト名は日本語で「〇〇すると△△になる」と書く。受け入れ条件を確かめるテストには、spec.md の番号をコメントで付ける（例：`// F2-3`）。番号で検索するときは、機能ごとなら `F1-`（ハイフンまで含めて `F11-` に当たらないようにする）、1件なら `F1-1\b`（末尾を区切って `F1-10` に当たらないようにする）と書く。`F1` だけで検索しない
- 整形は ktlint（設定は `.editorconfig`）に従う。理由は [docs/adr/T002_ktlint.md](docs/adr/T002_ktlint.md)
- 本番コードに `!!` を使わない → `?:` や `requireNotNull` で理由を書く
- 文字コードは UTF-8、作業ツリーの改行は CRLF（`.editorconfig`・`.gitattributes` に従う）。`gradlew`・`*.sh` は LF、`*.ps1` は BOM 付き。`*.ps1` を書き換えたら BOM が残っているか確かめる（理由は [docs/adr/T012_encoding.md](docs/adr/T012_encoding.md)）

## 作業の進め方（必ず守る）
1つのタスク（[docs/tasks.md](docs/tasks.md) の1行）を、次の順に担当を替えて進める。担当の詳しい指示は `.claude/agents/` にある（Claude 以外の AI も同じ分担で動く）。

| 順 | 担当 | やること | 次に進む条件 |
|---|---|---|---|
| 1 | 計画担当（planner） | spec を読んで計画を書く。コードは書かない | — |
| 2 | レビュー担当（reviewer） | 計画をレビューし、文章を整える | 指摘が解決した |
| 3 | **開発者** | 計画を承認する | 計画の「状態」が「承認済み」で、「承認」欄に日付が入っている |
| 4 | テスト担当（test-writer） | 作業ブランチを作り、受け入れ条件のテストを実装より先に書く | コンパイルが通り、新しいテストが失敗する |
| 5 | 実装担当（implementer） | テストが通るように本番コードを書き、作業ブランチにコミットする | `scripts\check.ps1` が通る |
| 6 | レビュー担当（reviewer） | コードの差分をレビューし、文章を整える | 指摘が解決した |
| 7 | 実装担当 | レビュー担当が直した文章を含めて `scripts\check.ps1` を流し直し、コミットして push し、PR を作る | — |
| 8 | **開発者** | PR をレビューしてマージする | — |

- 計画が承認されるまで、テストも実装も始めない
- 担当は自分の範囲だけを行い、終わったら次の担当に渡す。範囲外の問題を見つけたら直さずに報告する
- レビューで指摘があれば、計画は計画担当に、コードは実装担当に戻して直させ、レビュー担当がもう一度確かめる。2往復しても解決しなければ開発者に相談する
- タスクの状態が変わったら、変えた担当が [docs/progress.md](docs/progress.md) の WBS の表を書き換える
- spec.md を変えるのは開発者だけ。AI は変更の案を出す
- 迷ったら推測で進めず質問する。分からない点は `TODO（要確認）` と書いて残す
- 設計判断をしたら [docs/adr/_template.md](docs/adr/_template.md) をコピーして ADR を足す
- 秘密情報と、push・削除など元に戻しにくい操作は [docs/security.md](docs/security.md) に従う

## 名前の付け方
| もの | 形 | 例 |
|---|---|---|
| 計画 | `docs/plans/<T番号>_<名前>.md`（[ひな形](docs/plans/_template.md)をコピー） | `docs/plans/T003_domain-model.md` |
| 作業ブランチ | `feature/<計画と同じ名前>` | `feature/T003_domain-model` |
| ADR | `docs/adr/<判断したタスクのT番号>_<名前>.md` | `docs/adr/T006_date-format.md` |

- T番号は3桁（`T001`）にし、ファイル名が番号順に並ぶようにする。名前は英小文字とハイフン
- 日付と連番は入れない（日付は計画の「承認」欄と git の履歴で分かる。連番は並行するブランチでぶつかる）

## 文章の書き方（書類・コメント・画面の文言）
- 用語は `docs/glossary.md` に合わせる
- 1文は短く（目安60字以内）。1つの文に1つのことを書く
- 見出しは階層を飛ばさない（`##` の次は `###`）。並べて比べるものは表にする
- コマンド・パス・コード上の名前は `` ` `` で囲む
- 誤字や不自然な文、レイアウトの崩れは、レビュー担当が意味を変えない範囲で直す（開発者が指摘しなくてよい）

## 失敗したときの扱い
`scripts\check.ps1` が失敗したら、「直すために何を変えるか」で次のどちらかに分ける。

**自分で直してよい（最大3回。3回で通らなければ止めて報告する）**
- コンパイルエラー、lint エラー
- テストの失敗のうち、今回の作業で書いた本番コードを直せば通るもの

**直さずに報告する**（失敗したテスト名、原因の見立て、直し方の案を添える）
- 既存のテストの期待値を変える・テストを消す必要があるもの。特に spec.md の番号（`// F2-3` など）が付いたテストは仕様そのものなので、変えるのは仕様の変更になる
- 今回の作業と関係ない機能のテストが落ちたもの
- 環境の問題（Java・SDK・Gradle・ダウンロード）。ビルド設定や環境変数を変えて回避しない
  - 例：`scripts/check.sh` の終了コード 2（Java 21 か Android SDK が見つからず、Gradle を呼ばなかった）
  - 例：Maven Central の一時的な HTTP 429。数分おいて1回だけ流し直してよい。流し直しは「自分で直してよい（最大3回）」の回数に数えない。それでも失敗したら報告する

## git と PR
- `main` に直接コミットしない → 作業ブランチにコミットして PR を作る
- マージ・`main` への push・force push は開発者がする。push と PR を作ってよい条件は [docs/security.md](docs/security.md) にある

## 禁止事項（代わりのやり方）
- 仕様にない機能を足す → 必要だと思ったら提案して、spec.md の更新から始める
- テストを消す・`@Ignore` で通す → 失敗の原因を直す。直せないなら報告する
- 失敗を握りつぶす `catch (e: Exception) {}` → 画面にエラーを出すか、呼び出し元に返す
- `GlobalScope` を使う → `viewModelScope` を使う
- `allowMainThreadQueries()` を使う → DAO を `suspend` か `Flow` にする
