# ADR T012_encoding: 文字コードと改行の決め方

- 状態：承認済み
- 日付：2026-12-03

## 背景
- 文字コードと改行の決まりがなかった。`.gitattributes`・`.editorconfig` もなかった
- 改行は、ほとんど LF で、`docs/spec.md` と `gradlew.bat` だけ CRLF だった
- `scripts/check.ps1` は日本語を含むのに BOM がなかった。Windows PowerShell 5.1 が Shift-JIS として読み、エラー文が文字化けしていた
- `gradlew` に git 上の実行権限がなく、Linux（クラウド）で `./gradlew` を動かせなかった
- 開発者の方針は「UTF-8、可能なら CRLF を優先」
- 開発は Windows の PC と Linux（クラウド）の両方で行う。PC ごとの `core.autocrlf` に左右されたくない

## 決定
- 文字コードは UTF-8 にする。BOM は付けない。`*.ps1` だけ BOM 付きにする
- 改行は、`.gitattributes` で次のように決める

| 場所 | 改行 |
|---|---|
| リポジトリの中（index） | LF（`text=auto` で正規化する） |
| 作業ツリー（ふつうのテキスト） | CRLF（`eol=crlf`。Windows でも Linux でも同じ） |
| 作業ツリー（`gradlew`・`*.sh`） | LF |
| 作業ツリー（`*.bat`・`*.cmd`・`*.ps1`） | CRLF（明示する） |
| バイナリ（`*.jar`・画像） | 変換しない |

- 編集ソフトの設定は `.editorconfig` で決める。末尾の改行を入れ、行末の空白を消す
- Markdown でも行末の空白を消す。改行を入れたいときは、空行で段落を分けるか、表・箇条書きにする
- `gradlew` に git 上の実行権限（`100755`）を付ける

## 検討した他の案
| 案 | 良い点 | 選ばなかった理由 |
|---|---|---|
| index も CRLF のまま保存する（`-text` や `autocrlf=false`） | 作業ツリーと index が同じで分かりやすい | git の標準と違い、Linux のツールや差分で `^M` が出る |
| 作業ツリーも LF にそろえる | 設定が単純。Linux と同じ | 開発者の方針（CRLF 優先）に合わない |
| `*.ps1` を BOM なしのまま、日本語を英語に替える | BOM を気にしなくてよい | 画面・書類を日本語にしている方針とずれる |
| `.gitattributes` の `working-tree-encoding` を使う | index は BOM なしにできる | BOM のためだけには大げさ。ツールの対応がまちまち |
| Markdown だけ行末の空白を残す | 行末の2つの空白の改行を使える | 今は使っておらず、見えない空白が残りやすい |

## 結果
- 良くなること
  - `core.autocrlf` の設定に関係なく、どの PC でも同じ改行になる
  - Windows PowerShell 5.1 で `scripts/check.ps1` のエラー文が文字化けしない
  - Linux（クラウド）で `./gradlew` が動く
- 我慢すること
  - `--renormalize` の前から使っている作業ツリーには、LF のファイルが残る。そろえ直すには、すべてコミットした後に `git rm -r --cached -q .` と `git reset --hard` を実行する
  - Linux でも作業ツリーが CRLF になる。シェルで読むと行末に `\r` が残るので、`tr -d '\r'` などで取る
- 今後気をつけること
  - AI の編集ツールや一部の編集ソフトは、保存のときに BOM を消すことがある。`*.ps1` を書き換えたら BOM が残っているか確かめる
  - AI が新しいファイルを LF で書くことがある。index では LF に直るので害はない
  - ktlint が CRLF の `.kt` を違反として扱わないかは、T002 で確かめる
  - Kotlin のコンパイラは、CRLF のソースの `"""…"""` の中の改行を LF として読む（T012 の確認項目 V-6 で確かめた）。複数行の文字列のテストで `"""…"""` を使ってよい
