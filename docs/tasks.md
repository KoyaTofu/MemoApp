# タスク一覧

1タスク＝AI が1回で終えられる大きさ。
機能実装は、1つの機能を3つの枝番（-1 設計・-2 単体テスト設計とテストのコード・-3 製造）に分ける。
作業ブランチと PR は、機能実装では機能ごとに1つ（3つの枝番で共有する）、ほかはタスクごとに1つ。
T番号は3桁の通し番号。一度付けた番号は付け直さず、新しいタスクは末尾の次の番号で足す（順番を変えたいときは、ここの並び順で表す）。
各タスクのテストと実装は、計画または設計書の承認を受けてから始める。上から順に進める。
いつ何が終わったかは [progress.md](progress.md) に記録する。
チェックは、PR を作る実装担当が PR の中で付ける（「完了」の記録と同じコミット。詳しくは progress.md の「書き方」）。

## 環境整備
- [x] T001 最小の Android プロジェクトと書類一式を作る
- [x] T012 文字コードと改行の統一：`.gitattributes` と `.editorconfig` を足し、既存のファイルをそろえる。方針は UTF-8・CRLF 優先（LF でないと動かない `gradlew`・`*.sh` は LF、`*.ps1` は BOM 付き）（番号は追加順のため T012。T002 より前に行う）
- [x] T013 クラウド（Linux）での検証：`scripts\check.ps1` と同じ確認をする `scripts/check.sh` を作り、AGENTS.md のコマンドの表に足す。Android SDK の入れ方を書類に残す（番号は追加順のため T013。T002 より前に行う）
- [x] T002 ktlint を入れて `scripts\check.ps1` で確かめる。Compose の関数名・日本語のテスト名の例外を設定する。`check.ps1 -x lint` の説明（「単体テストだけ」）が変わらないか確かめる（依存追加：ktlint の Gradle プラグイン。承認が必要）
- [x] T014 工程の見直し：区分と工程の順を変え、機能実装を枝番に分ける。書類のフォルダーを工程ごとに分け、spec.md を `docs/requirements/` に移す（番号は追加順のため T014。T003 より前に行う）

## 要件定義
- [ ] T015 概念設計とユーザーシナリオ：`docs/requirements/concept.md`・`docs/requirements/scenarios.md` を作る。中身を決めるのは開発者で、AI は案を出す

## シナリオテスト設計
- [ ] T016 ユーザーシナリオごとに、実機で行うテストの手順と期待する結果を `docs/test-design/scenario-test.md` に書く

## 画面設計
- [ ] T011 画面のモックアップ：一覧・編集・削除の確認・破棄の確認の4画面を SVG で `docs/design/mockups/` に作り、`docs/design/screens.md` から参照する。開発者が承認したら、`docs/requirements/spec.md` の TODO（日時の表示形式・空のときの保存ボタン・一覧の長押し削除）を決める（番号は追加順のため T011。T017 より前に行う）

## 結合テスト設計
- [ ] T017 画面・ViewModel・Repository・Room をつないで確かめるテストを `docs/test-design/integration-test.md` に設計する

## 土台の製造
- [ ] T003 domain：`Memo`・`MemoBody`・見出しの取り出し・`MemoRepository` のインターフェースと、素の JUnit のテスト
- [ ] T004 data：Room の Entity・DAO・`RoomMemoRepository` と、そのテスト（依存追加：Room・KSP。承認が必要）
- [ ] T005 画面遷移の土台：Navigation Compose で一覧と編集の2画面をつなぐ（依存追加：Navigation Compose・lifecycle-viewmodel-compose・lifecycle-runtime-compose。承認が必要）

## 機能実装（F1〜F4 メモの基本操作）
- T006 F1 メモ一覧：一覧の表示・0件の案内・タップで編集へ（設計書 `docs/design/F1_memo-list.md`・ブランチ `feature/T006_memo-list`）
  - [ ] T006-1 設計（基本設計・詳細設計）
  - [ ] T006-2 単体テスト設計とテストのコード（失敗するテスト）
  - [ ] T006-3 製造（`check` を通して PR を作る）
- T007 F2 メモ作成：追加ボタン・保存ボタン・空のメモは保存しない（設計書 `docs/design/F2_memo-create.md`・ブランチ `feature/T007_memo-create`）
  - [ ] T007-1 設計（基本設計・詳細設計）
  - [ ] T007-2 単体テスト設計とテストのコード（失敗するテスト）
  - [ ] T007-3 製造（`check` を通して PR を作る）
- T008 F3 メモ編集：既存メモの編集・保存・未保存の破棄確認（設計書 `docs/design/F3_memo-edit.md`・ブランチ `feature/T008_memo-edit`）
  - [ ] T008-1 設計（基本設計・詳細設計）
  - [ ] T008-2 単体テスト設計とテストのコード（失敗するテスト）
  - [ ] T008-3 製造（`check` を通して PR を作る）
- T009 F4 メモ削除：確認ダイアログ付きの削除（設計書 `docs/design/F4_memo-delete.md`・ブランチ `feature/T009_memo-delete`）
  - [ ] T009-1 設計（基本設計・詳細設計）
  - [ ] T009-2 単体テスト設計とテストのコード（失敗するテスト）
  - [ ] T009-3 製造（`check` を通して PR を作る）

## テスト実施
- [ ] T018 結合テストの実施：T017 の設計のとおりにテストを書いて流す（番号は追加順のため T018。T010 より前に行う）
- [ ] T010 シナリオテストの実施：実機（Android 10）で T016 の手順を一通り行う（開発者が実施）
