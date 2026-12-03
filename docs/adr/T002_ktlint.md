# ADR T002_ktlint: ktlint の入れ方と書式

- 状態：提案中
- 日付：2026-12-03

## 背景
- Kotlin の整形の決まりがなく、自動で確かめる仕組みもなかった
- 確認は `scripts\check.ps1`・`scripts/check.sh`（中身は `gradlew check`）の1つにまとめたい
- AGP 9 は Kotlin を内蔵していて、`org.jetbrains.kotlin.android` を適用していない
- Compose の関数名は大文字で始まる。テスト名は日本語で書く（AGENTS.md）
- 作業ツリーの改行は CRLF である（T012）

## 決定
- ktlint を Gradle プラグイン ktlint-gradle（`org.jlleitschuh.gradle.ktlint` 14.2.0）で入れる。ktlint 本体は 1.8.0 に固定する
- プラグインは `app` とルートの両方に適用する。ルートの `build.gradle.kts`・`settings.gradle.kts` も検査するため
- ルートには `check` がなかったので、Gradle 組み込みの `base` プラグインを足して作る
- 書式は `android_studio` にする。`.editorconfig` の `ktlint_code_style` だけで決める
- ktlint-gradle の `ktlint { android.set(...) }` の設定は使わない（決める場所を1つにするため）
- 規則の例外は次の2つだけにする

| 対象 | 例外 | 理由 |
|---|---|---|
| `*.kt`・`*.kts` | `@Composable` の関数は `function-naming` の対象外 | Compose の関数名は大文字で始めるため |
| `app/src/test/**/*.kt` | `function-naming` を止める | テスト名を日本語で書くため |

- 単体テストだけを動かすときの ktlint の外し方：TODO（要確認）。計画の案 1（`-x lint -x ktlintCheck`）では外れなかった。ktlint-gradle 14.2.0 は、`check` に `ktlintCheck` ではなく、ソースごとの検査タスクを直接つなぐため

## 検討した他の案
| 案 | 良い点 | 選ばなかった理由 |
|---|---|---|
| Spotless（`com.diffplug.spotless`）の ktlint | 対象のファイルを glob で明示できる | ktlint-gradle が AGP 9 で `.kt` を検査できたため。予備の案として残す |
| ktlint の CLI を `check.ps1`・`check.sh` から呼ぶ | Gradle に依存を足さない | CLI を PC とクラウドの両方に入れる必要がある |
| 書式を `ktlint_official` にする | ktlint の既定で、規則が多い | Android Studio の既定の整形と食い違う箇所が増える |
| 検査を `app` だけにする | 設定が少ない | ルートの2つの `.kts` が整形の決まりから外れる |

## 結果
- `check.ps1`・`check.sh` の1回で、Android lint・ktlint・単体テストが動く
- 整形は `ktlintFormat` で自動で直せる。`.editorconfig` の `end_of_line = crlf` に従い、改行は CRLF のまま残る
- `android_studio` では、末尾のカンマ（trailing comma）を付けない。引数が1行に収まれば1行にまとめる
- ktlint の版を上げるときは、規則が増えて既存のコードが失敗することがある。`ktlintFormat` で直してから上げる
