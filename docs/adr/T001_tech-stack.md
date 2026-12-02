# ADR T001_tech-stack: 技術スタック

- 状態：承認済み
- 日付：2026-12-02

## 背景
自分専用のメモアプリを作り直す。機能は一覧・作成・編集・削除だけ。端末は Android 10。技術の選定は AI に任された。

## 決定
- UI：Jetpack Compose + Material3
- 保存：Room（端末内のみ、通信なし）
- 画面遷移・状態：Navigation Compose、ViewModel + StateFlow
- DI：ライブラリを使わず手書き（`Application` で Repository を作り、ViewModel のファクトリーに渡す）
- テスト：JUnit4 + Robolectric（PC 上で画面のテストまで動かす）
- minSdk 29 / compileSdk・targetSdk 37

## 検討した他の案
| 案 | 良い点 | 選ばなかった理由 |
|---|---|---|
| Hilt | 大きくなっても依存の管理が楽 | 2画面のアプリには仕組みが重い。注釈やモジュールの管理が増え、ビルドも遅くなる |
| DataStore / ファイル保存 | 依存が少ない | 一覧の並べ替えや1件の更新・削除は Room のほうが素直 |
| XML レイアウト | ネット上の解説が多い | 新しく作るなら Compose が標準。テストも書きやすい |
| 実機・エミュレーターでの UI テスト | 本物の環境で確かめられる | 遅く、AI が1コマンドで回せない。手での確認は T010 で行う |

## 結果
- 依存が少なく、AI が `scripts\check.ps1` 1つで lint とテストを回せる
- Robolectric を SDK 36 で動かすため、テストに Java 21 が必要（PC の既定は Java 17）
- 画面やデータが増えて手書きの DI がつらくなったら、Hilt の導入を新しい ADR で検討する
