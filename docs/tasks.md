# タスク一覧

1タスク＝AI が1回で終えられる大きさ（1つの作業ブランチ・1つの PR）。
T番号は3桁の通し番号。一度付けた番号は付け直さず、新しいタスクは末尾の次の番号で足す（順番を変えたいときは、ここの並び順で表す）。
各タスクのテストと実装は、計画（`docs/plans/`）の承認を受けてから始める。上から順に進める。
いつ何が終わったかは [progress.md](progress.md) に記録する。

## 準備
- [x] T001 最小の Android プロジェクトと書類一式を作る
- [ ] T012 文字コードと改行の統一：`.gitattributes` と `.editorconfig` を足し、既存のファイルをそろえる。方針は UTF-8・CRLF 優先（LF でないと動かない `gradlew`・`*.sh` は LF、`*.ps1` は BOM 付き）（番号は追加順のため T012。T002 より前に行う）
- [ ] T013 クラウド（Linux）での検証：`scripts/check.ps1` と同じ確認をする `scripts/check.sh` を作り、AGENTS.md のコマンドの表に足す。Android SDK の入れ方を書類に残す（番号は追加順のため T013。T002 より前に行う）
- [ ] T002 ktlint を入れて `scripts\check.ps1` で確かめる。Compose の関数名・日本語のテスト名の例外を設定する。`check.ps1 -x lint` の説明（「単体テストだけ」）が変わらないか確かめる（依存追加：ktlint の Gradle プラグイン。承認が必要）

## 土台（画面より下の層と、画面の設計）
- [ ] T003 domain：`Memo`・`MemoBody`・見出しの取り出し・`MemoRepository` のインターフェースと、素の JUnit のテスト
- [ ] T004 data：Room の Entity・DAO・`RoomMemoRepository` と、そのテスト（依存追加：Room・KSP。承認が必要）
- [ ] T011 画面のモックアップ：一覧・編集・削除の確認・破棄の確認の4画面を SVG で `docs/mockups/` に作る。開発者が承認したら spec.md から参照し、spec.md の TODO（日時の表示形式・空のときの保存ボタン・一覧の長押し削除）を決める（番号は追加順のため T011。T005 より前に行う）
- [ ] T005 画面遷移の土台：Navigation Compose で一覧と編集の2画面をつなぐ（依存追加：Navigation Compose・lifecycle-viewmodel-compose・lifecycle-runtime-compose。承認が必要）

## 機能（F1〜F4 メモの基本操作）
- [ ] T006 F1 メモ一覧：一覧の表示・0件の案内・タップで編集へ
- [ ] T007 F2 メモ作成：追加ボタン・保存ボタン・空のメモは保存しない
- [ ] T008 F3 メモ編集：既存メモの編集・保存・未保存の破棄確認
- [ ] T009 F4 メモ削除：確認ダイアログ付きの削除

## 仕上げ
- [ ] T010 実機（Android 10）で受け入れ条件を一通り手で確認する（開発者が実施）
