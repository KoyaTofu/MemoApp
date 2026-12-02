# ADR T001_layering: 層の分け方（MVVM＋domain パッケージ）

- 状態：承認済み
- 日付：2026-12-02

## 背景
目的の1つが「コードの質を上げる」こと。業務ルール（空のメモは保存しない、見出し＝1行目など）を、Android に依存しない形で分けてテストしたい。一方で、機能は一覧・作成・編集・削除だけで小さい。

## 決定
- 画面側は MVVM（Composable・ViewModel・Model）
- パッケージを `ui`・`domain`・`data` に分け、依存の向きを `ui → domain ← data` にする
- `domain` には `Memo`、業務ルール、`MemoRepository` のインターフェースを置き、`android.*`・`androidx.*` を import しない
- 本文は値クラス `MemoBody` にし、空（空白・改行だけ）の本文は作れないようにする
- UseCase クラスは作らない。ViewModel から `MemoRepository` を直接呼ぶ

## 検討した他の案
| 案 | 良い点 | 選ばなかった理由 |
|---|---|---|
| ui と data の2層（ルールは ViewModel） | クラスが最少 | ルールが画面に散らばり、素の JUnit でテストしにくい |
| UseCase を入れた3層 | 大きなアプリの定番 | この規模では Repository を呼ぶだけの薄いクラスが並ぶ |
| 別モジュール `:domain` | Android 依存をコンパイラが防ぐ | モジュールとビルド設定が増える。今の規模ではルールで守れば足りる |

## 結果
- 業務ルールを Robolectric なしの速い単体テストで確かめられる
- 空のメモを保存してしまうバグを、型で防げる
- `domain` が Android に依存しないことはルールでしか守れない。破られることが増えたら、別モジュールへの切り出しを新しい ADR で検討する
