# 進捗（WBS）

タスクの中身は [tasks.md](tasks.md)、ここは「いつ何をしたか」の記録。

**完了 4 / 13**（最終更新：2026-12-04）

## WBS
| WBS | T番号 | 作業 | 状態 | 着手日 | 完了日 | 計画・PR |
|---|---|---|---|---|---|---|
| 1 | | **準備** | | | | |
| 1.1 | T001 | 最小の Android プロジェクトと書類一式 | 完了 | 2026-12-02 | 2026-12-03 | 最初のコミット（PR なし） |
| 1.2 | T012 | 文字コードと改行の統一 | 完了 | 2026-12-03 | 2026-12-03 | [計画](plans/T012_encoding.md)・PR #2 |
| 1.3 | T013 | クラウドでの検証（`scripts/check.sh`） | 完了 | 2026-12-03 | 2026-12-03 | [計画](plans/T013_cloud-check.md)・PR #3 |
| 1.4 | T002 | ktlint の導入 | 完了 | 2026-12-03 | 2026-12-03 | [計画](plans/T002_ktlint.md)・PR #4 |
| 2 | | **土台** | | | | |
| 2.1 | T003 | domain（Memo・MemoBody・MemoRepository） | 未着手 | | | |
| 2.2 | T004 | data（Room） | 未着手 | | | |
| 2.3 | T011 | 画面のモックアップ | 未着手 | | | |
| 2.4 | T005 | 画面遷移の土台 | 未着手 | | | |
| 3 | | **機能（F1〜F4）** | | | | |
| 3.1 | T006 | F1 メモ一覧 | 未着手 | | | |
| 3.2 | T007 | F2 メモ作成 | 未着手 | | | |
| 3.3 | T008 | F3 メモ編集 | 未着手 | | | |
| 3.4 | T009 | F4 メモ削除 | 未着手 | | | |
| 4 | | **仕上げ** | | | | |
| 4.1 | T010 | 実機での確認（開発者が実施） | 未着手 | | | |

## 完了の記録（新しい順）
| 日付 | T番号 | できたこと |
|---|---|---|
| 2026-12-03 | T002 | ktlint（ktlint-gradle 14.2.0・ktlint 1.8.0）を入れ、`check` で Android lint・ktlint・単体テストがまとめて動くようにした。書式は `android_studio`。確認の結果は下の「T002 の確認」 |
| 2026-12-03 | T013 | `scripts/check.sh` と `scripts/setup-android-sdk.sh` を足し、クラウド（Linux）で `check` が通るようにした。SDK の入れ方は `docs/cloud-setup.md`。確認の結果は下の「T013 の確認」 |
| 2026-12-03 | T012 | `.gitattributes`・`.editorconfig` を足し、UTF-8・CRLF（`gradlew`・`*.sh` は LF、`*.ps1` は BOM 付き）にそろえた。PC での確認は下の「T012 の PC での確認」 |
| 2026-12-03 | T001 | 最小の Android プロジェクト（`scripts\check.ps1` が通る）と、AI 向けの書類一式・4担当の定義 |

## T002 の確認（2026-12-03）
計画の「テスト方針」の V-1〜V-9 を確かめた。詳しい結果は [計画](plans/T002_ktlint.md) の「確認の結果」にある。

| 確かめたこと | 結果 |
|---|---|
| V-1：既存のコード（CRLF）で `check` が通る | 通った（クラウドの `check.sh` と、PC の `check.ps1` の両方） |
| V-2：ktlint が `.kt` を検査している | 通った。`app/src/main`・`app/src/test` に入れた違反で失敗した |
| V-3：Compose の関数名の例外が効く | 通った（`android_studio` が効いている） |
| V-4：日本語のテスト名の例外がテストにだけ効く | 通った |
| V-5：`-x lint` で Android lint が外れ、単体テストは動く | 通った |
| V-6：`-x lint` でも ktlint が動く | 通った（説明を「ktlint＋単体テスト（Android lint を除く）」にした根拠） |
| V-7：ルートの `.kts` が検査されている | 通った |
| V-8：整形で改行も中身も変わらない | 通った |
| V-9：`check.ps1` の BOM と CRLF が保たれている | 通った |

- 途中で計画を変えた。`-x ktlintCheck` では ktlint が外れなかったため、説明を変える案 2 で再承認を受けた
- PC では開発者が確かめた。`check.ps1`（引数なしと `-x lint`）が通った
- Android Studio の同期は、Rabbit 2（2026.2.2）に更新した後に通った（古い版は AGP 9.5.1 に未対応だった）
- 同期で Android Studio が作った `gradle/gradle-daemon-jvm.properties` は、範囲外なのでコミットしていない

## T013 の確認（2026-12-03）
計画の「テスト方針」の V-1〜V-12 を確かめた。詳しい結果は [計画](plans/T013_cloud-check.md) の「確認の結果」にある。

| 確かめたこと | 結果 |
|---|---|
| V-1：クラウドで `bash scripts/check.sh` が通る | 通った。Maven Central の HTTP 429 で3回失敗し、数分おいて流し直した |
| V-2〜V-7：引数の受け渡し・終了コード・Java と SDK の決め方・別のディレクトリからの実行 | 通った |
| V-8：新しいセッションで SDK の入れ方が再現できる | 通った（下に詳しく書く） |
| V-9：`*.sh` の改行（LF）と実行権限（`100755`） | 通った |
| V-10：PC で `scripts\check.ps1` が今までどおり通る | 通った（開発者が PC で確かめた） |
| V-11：個人情報を書いていない | 通った |
| V-12：SHA-256 の照合が効く | 通った。1文字変えると終了コード 1 で止まった |

V-8 は、マージの後に進行役が確かめた。
- セットアップスクリプトの後に始まった最初のセッションで、手で何も入れずに確かめた
- `/opt/android-sdk` に `build-tools/36.0.0`・`platforms/android-37.0`・`licenses/android-sdk-license` があった
- `bash scripts/check.sh` は1回目に Maven Central の HTTP 429 で失敗した（`org.apache.groovy:groovy:4.0.29` の pom）
- 4分おいて流し直すと `BUILD SUCCESSFUL` になった（単体テスト1件成功、失敗0）

## T012 の PC での確認（2026-12-03）
| 確かめたこと | 結果 |
|---|---|
| V-5：Windows PowerShell 5.1 が BOM 付きの `check.ps1` の日本語を読む | `True` |
| `scripts\check.ps1` | 通った |
| 作業ツリーを CRLF にそろえ直す | 開発者の承認を受けて `git rm -r --cached -q .` → `git reset --hard` を行った。`git ls-files --eol` で、`gradlew`（`eol=lf`）と `gradle-wrapper.jar`（バイナリ）以外はすべて `w/crlf` |
| V-9 の後半：CRLF の書類を Claude Code が読む | 新しいセッションで `AGENTS.md` が読まれていた。サブエージェントの一覧に planner・reviewer・test-writer・implementer の4つが出た |

- 補足：今の Claude Code には `/agents` の画面がない（「The /agents wizard has been removed」と出る）
- 担当が読み込まれたかは、「使えるサブエージェントの種類を一覧にして」と聞いて確かめた

## 書き方
- 状態は次のどれかにする：未着手 → 計画中 → 承認待ち → 承認済み → テスト中 → 実装中 → レビュー中 → PR 待ち → 完了
- 状態を変えた担当が、その場で WBS の表を書き換える。「完了」は PR がマージされたときに進行役が付け、「完了の記録」の先頭に1行足し、`tasks.md` のチェックも付ける
- 日付は日本時間の `YYYY-MM-DD`。着手日は計画を書き始めた日、完了日はマージした日
- 「計画・PR」には計画ファイルへのリンクと PR の番号を書く
- 「完了 n / 全数」と最終更新日も、書き換えるたびに直す。タスクを足したら WBS に行を足す
- 作業ブランチで書き換えた内容は、マージされるまで `main` には反映されない
