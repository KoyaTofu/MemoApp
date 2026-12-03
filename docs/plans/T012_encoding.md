# 実装計画 T012：文字コードと改行の統一

- 対象の仕様：`docs/spec.md` に該当なし（開発の土台のタスクのため、受け入れ条件の F番号はない）
- 対象のタスク：`docs/tasks.md` の T012
- 状態：承認済み
- 承認：2026-12-03（「確認したいこと」は、開発者が推奨案で決めた）

## 設計方針

### 今の状態（進行役の調べ）
| 項目 | 今の状態 |
|---|---|
| 文字コード | 追跡中のファイルはすべて UTF-8（BOM なし） |
| `.gitattributes`・`.editorconfig` | ない |
| 改行 | ほとんど LF。`docs/spec.md` と `gradlew.bat` だけ CRLF（リポジトリの中も CRLF） |
| `gradlew` の実行権限 | git 上で付いていない（`100644`） |
| `scripts/check.ps1` | 日本語を含むのに BOM がない。Windows PowerShell 5.1 が Shift-JIS として読み、エラー文が文字化けする |
| 行末の空白 | 追跡中のファイルにはない（計画担当が検索で確かめた） |

### 方針（開発者の方針：UTF-8、可能なら CRLF を優先）
- 文字コードは UTF-8 にする。`*.ps1` だけ BOM 付きにする
- 改行は次のように分ける

| 場所 | 改行 | 理由 |
|---|---|---|
| リポジトリの中（index） | LF | git の標準。`text=auto` で正規化する。差分や他のツールで扱いやすい |
| 作業ツリー（ふつうのテキスト） | CRLF | 開発者の方針。`eol=crlf` にすると Windows でも Linux（クラウド）でも CRLF になる |
| 作業ツリー（`gradlew`・`*.sh`） | LF | シェルは CRLF だと `\r` を命令の一部として読み、動かない |
| 作業ツリー（`*.bat`・`*.cmd`・`*.ps1`） | CRLF | Windows 用。`*.bat` は LF だとラベルの解釈がずれることがある |
| バイナリ（`*.jar`・画像など） | 変換しない | 変換すると壊れる |

- `core.autocrlf` の設定（PC ごとに違う）に左右されないよう、`.gitattributes` で決める
- 編集ソフトの設定は `.editorconfig` で決める。Android Studio・VS Code が読む
- この判断は ADR `docs/adr/T012_encoding.md` に残す

### `.gitattributes` の内容
| 行 | 意味 |
|---|---|
| `* text=auto eol=crlf` | テキストと判定したファイルは、index では LF、作業ツリーでは CRLF にする |
| `/gradlew text eol=lf` | `gradlew` は作業ツリーでも LF |
| `*.sh text eol=lf` | シェルスクリプトは LF（T013 の `scripts/check.sh` も対象） |
| `*.bat text eol=crlf`・`*.cmd text eol=crlf`・`*.ps1 text eol=crlf` | Windows 用のスクリプトは CRLF（明示する） |
| `*.jar binary` | Gradle Wrapper の jar |
| `*.png binary`・`*.jpg binary`・`*.jpeg binary`・`*.gif binary`・`*.webp binary`・`*.ico binary` | 画像（今はないが、スクリーンショットなどに備える） |

- `*.svg`（T011 のモックアップ）はテキストとして扱う。`* text=auto` で足りるため、行は足さない
- 秘密情報の `*.jks`・`*.keystore` は `.gitignore` で外しているので、ここには書かない

### `.editorconfig` の内容
| 節 | 設定 | 理由 |
|---|---|---|
| 先頭 | `root = true` | 親フォルダの `.editorconfig` を読まない |
| `[*]` | `charset = utf-8`、`end_of_line = crlf`、`insert_final_newline = true`、`trim_trailing_whitespace = true` | 方針どおり。末尾の改行と行末の空白をそろえる |
| `[*.{kt,kts}]` | `indent_style = space`、`indent_size = 4` | Kotlin の標準。T002 の ktlint（`android_studio`）とも合う |
| `[*.xml]` | `indent_style = space`、`indent_size = 4` | 今の `themes.xml` などに合わせる |
| `[*.ps1]` | `charset = utf-8-bom`、`indent_style = space`、`indent_size = 4` | Windows PowerShell 5.1 が UTF-8 として読むため |
| `[/gradlew]` | `end_of_line = lf` | `.gitattributes` の `/gradlew` と範囲をそろえる（先頭の `/` で、直下の `gradlew` だけにする） |
| `[*.sh]` | `end_of_line = lf` | `.gitattributes` の `*.sh` と合わせる |
| `[*.{bat,cmd}]` | `end_of_line = crlf` | `[*]` と同じだが、明示する |
| `[*.md]` | 特に足さない（`[*]` のまま。行末の空白は消す） | 下の「Markdown の行末の空白」を参照 |

- T002 は、この `.editorconfig` に ktlint の節を足す。ここでは ktlint の設定を書かない

### Markdown の行末の空白
- Markdown では、行末の2つの空白が「改行（`<br>`）」の意味になる
- 今の書類には、行末の空白が1つもない（計画担当が検索で確かめた）
- このため、Markdown でも `trim_trailing_whitespace = true` にする
- 改行を入れたいときは、空行で段落を分けるか、表・箇条書きにする

| 案 | 良い点 | 選ぶか |
|---|---|---|
| A `[*.md]` も `trim_trailing_whitespace = true` | 見えない空白で表示が変わる事故がない。設定が少ない | **選ぶ** |
| B `[*.md]` だけ `false` | 行末の2つの空白の改行を使える | 選ばない。今は使っておらず、見えない空白が残りやすい |

### 既存のファイルをそろえる手順
コミットは2つに分け、レビューしやすくする。

1. 1つ目のコミット：`.gitattributes`・`.editorconfig`・ADR・AGENTS.md の追記を足す
2. 2つ目のコミット：既存のファイルをそろえる
   - 先に `git status` が空であることを確かめる。`--renormalize .` は、関係ない変更や、Linux で付いた実行権限の変更も一緒に index に入れてしまうため。空でなければ止めて報告する
   - `git add --renormalize .` で index の改行を LF にそろえる（変わるのは `docs/spec.md` と `gradlew.bat` の見込み）
   - `git update-index --chmod=+x gradlew` で実行権限を付ける
   - `scripts/check.ps1` を BOM 付きの UTF-8 に保存し直す。中身は変えない
     - 例：`[IO.File]::WriteAllText($path, [IO.File]::ReadAllText($path), [Text.UTF8Encoding]::new($true))`（`$path` は絶対パス）
   - 末尾に改行がないファイルがあれば、改行を足す（今はない見込み。レビュー担当の再現でも見つかっていない）
3. 作業ツリーの改行は、`--renormalize` では変わらない（index だけが変わる）
   - 確かめは、一時フォルダに作業ブランチを clone して行う（「テスト方針」の V-2）
   - 今の作業ツリーを CRLF にそろえ直すかどうかは、確認したいこと 4 で決める

### 選ばなかった案
| 案 | 良い点 | 選ばなかった理由 |
|---|---|---|
| index も CRLF のまま保存する（`-text` や `autocrlf=false`） | 作業ツリーと index が同じで分かりやすい | git の標準と違い、Linux のツールや差分で `^M` が出る。今も LF と CRLF が混ざっている |
| 作業ツリーも LF にそろえる | 設定が単純。Linux と同じ | 開発者の方針（CRLF 優先）に合わない |
| `*.ps1` を BOM なしのまま、日本語を英語に替える | BOM を気にしなくてよい | 画面・書類を日本語にしている方針とずれる。PowerShell 5.1 の読み方の問題は残る |
| `.gitattributes` の `working-tree-encoding` を使う | index は BOM なしにできる | BOM のためだけには大げさ。ツールの対応がまちまち |

## 変更するファイル
| ファイル | 追加/変更/削除 | 内容 |
|---|---|---|
| `.gitattributes` | 追加 | 「`.gitattributes` の内容」のとおり |
| `.editorconfig` | 追加 | 「`.editorconfig` の内容」のとおり |
| `docs/adr/T012_encoding.md` | 追加 | 改行（index は LF・作業ツリーは CRLF）・`gradlew`・`*.sh` の LF・`*.ps1` の BOM・Markdown の行末の空白の判断を残す |
| `AGENTS.md` | 変更 | 「コーディング規約」に1行足す：「文字コードは UTF-8、改行は CRLF（`.editorconfig`・`.gitattributes` に従う）。`gradlew`・`*.sh` は LF、`*.ps1` は BOM 付き」。`*.ps1` を書き換えたら BOM が残っているか確かめる、とも書く（確認したいこと 5） |
| `docs/spec.md` | 変更（改行だけ） | index の改行を CRLF から LF にする。中身は変えない |
| `gradlew.bat` | 変更（改行だけ） | index の改行を CRLF から LF にする（作業ツリーは CRLF のまま） |
| `gradlew` | 変更（権限だけ） | 実行権限を付ける（`100644` → `100755`） |
| `scripts/check.ps1` | 変更（BOM だけ） | 先頭に BOM を足す。中身は変えない |
| 末尾に改行がない既存のファイル | 変更（必要なときだけ） | 末尾に改行を足す。どのファイルを直したかは報告に書く |
| `docs/progress.md` | 変更 | T012 の状態・着手日・計画へのリンクを書く（計画担当は `docs/plans/` 以外を書き換えないため、進行役か次の担当が行う） |

## 依存ライブラリ・DB・権限の変更
- 追加・更新するライブラリ：なし
- DB スキーマの変更：なし
- `AndroidManifest.xml` の権限の変更：なし
- 参考：`gradlew` の実行権限（ファイルの権限）を変える。Android の権限とは別のもので、承認の対象ではない

## リスク
- **他のブランチとのぶつかり**：`docs/spec.md` と `gradlew.bat` の全行が差分になる。T012 をマージする前に作ったブランチは、マージのときにぶつかる。T002 などの作業ブランチは、T012 のマージ後に作る
- **作業ツリーが混ざる**：`--renormalize` は index だけを変える。既存の作業ツリーには LF のファイルが残る。index は正しいので動きには影響しないが、`git ls-files --eol` の `w/` の欄がそろわない（確認したいこと 4）
- **AI の編集ツールの改行**：AI が新しいファイルを LF で書くことがある。index では LF に直るので害はないが、作業ツリーでは混ざる
- **BOM が消える**：AI の編集ツールや一部の編集ソフトは、保存のときに BOM を消すことがある。消えると再び文字化けする。AGENTS.md に「`*.ps1` を書き換えたら BOM を確かめる」と書いて防ぐ
- **Kotlin の複数行の文字列**：作業ツリーの `.kt` が CRLF になる。`"""…"""` の中の改行が `\r\n` として読まれると、テストの期待値（例：T003 の見出しの取り出し）がずれるおそれがある。Kotlin のコンパイラは読み込みのときに改行を LF にそろえる見込みだが、確かめていない。このタスクの V-6 で確かめる（確認したいこと 7）
- **ktlint と CRLF**：T002 の ktlint が CRLF の `.kt` を違反として扱うと、`check` が落ちる（確認したいこと 6）
- **ビルドへの影響**：`*.kts`・`*.properties`・`*.xml` が CRLF になる。Gradle と aapt は CRLF を読めるので、影響はない見込み。V-6 で確かめる
- **Linux での `gradlew`**：実行権限と LF がそろわないと、クラウドで `./gradlew` が動かない。V-3・V-8 で確かめる
- **Claude Code が CRLF の書類を読む**：Linux（クラウド）でも、`CLAUDE.md`（`@AGENTS.md` の取り込み）と `.claude/agents/*.md` が CRLF になる。`.claude/agents/*.md` の先頭の YAML（`name`・`tools` など）を CRLF で読めないと、サブエージェントが一覧に出ない。V-9 で確かめる
- **`git add` の警告**：Linux などで LF のファイルを `git add` すると「LF will be replaced by CRLF」と出る。作業ツリーを次に書き出すときの予告で、index は LF のままなので害はない
- **シェルでの読み込み**：作業ツリーのテキストが CRLF になるので、シェルで読むと行末に `\r` が残る。下の「T013 への引き継ぎ」を参照

### T013 への引き継ぎ
T013 の `scripts/check.sh` は、CRLF の作業ツリーで動く。次の点に気をつける。

| 場面 | 気をつけること |
|---|---|
| CRLF のテキスト（`*.properties`・`*.toml` など）をシェルで読む | 値の末尾に `\r` が付く。`tr -d '\r'` などで取ってから使う |
| `grep 'xxx$'` で行末を探す | `$` の前に `\r` があるので当たらない。`grep -P 'xxx\r?$'` のように `\r` を許す（GNU grep の基本正規表現では `\r` が CR にならないため、`-P` を使う） |
| `scripts/check.sh` 自体 | `*.sh` は `eol=lf` で LF になる。実行権限は `git update-index --chmod=+x` で付ける |

## テスト方針
- このタスクには spec.md の受け入れ条件（F番号）がない。このため、F番号付きのテストは書かない
- 代わりに、次の確認項目（V-1〜V-9）で確かめる。確かめ方は「コマンドを実行し、結果を報告に書く」
- コマンドは Bash（Git Bash か Linux）と PowerShell のどちらで実行するかを書き分けた

| 受け入れ条件 | テスト（クラス名・テスト名） | 種類（単体/Robolectric UI） |
|---|---|---|
| 該当なし（F番号なし） | — | — |
| V-1 index の改行が LF にそろっている | `git ls-files --eol` で、テキストのファイルがすべて `i/lf` になっている。`gradle/wrapper/gradle-wrapper.jar` は `i/-text w/-text attr/-text` になっている（`--eol` の `attr/` の欄は `text`・`eol` の属性だけを出すため、`binary` とは出ない）。`i/crlf`・`i/mixed` が1つもない | 手で実行 |
| V-2 作業ツリーの改行が方針どおり | 一時フォルダ（リポジトリの外）に作業ブランチを `git clone` し、その中で `git ls-files --eol` を見る。`gradlew`・`*.sh` は `w/lf`、そのほかのテキストは `w/crlf` になっている。clone した直後に `git status` が「変更なし」。clone の場所は、報告と PR に `%TEMP%\...` の形で書く（ユーザー名の入ったパスを出さない）。確かめた後の削除は開発者に任せる | 手で実行 |
| V-3 `gradlew` に実行権限がある | `git ls-files -s gradlew` の先頭が `100755` | 手で実行 |
| V-4 BOM が `*.ps1` にだけある | Bash：`head -c 3 scripts/check.ps1 \| od -An -tx1` が `ef bb bf`。`git ls-files \| xargs file \| grep -i bom` に出るのが `scripts/check.ps1` だけ（PowerShell なら `[IO.File]::ReadAllBytes("<絶対パス>")[0..2]` が `239 187 191`） | 手で実行 |
| V-5 Windows PowerShell 5.1 が `check.ps1` の日本語を正しく読む | PowerShell から実行する（Git Bash からは実行しない）。カレントディレクトリをリポジトリの直下にして、`powershell -NoProfile -ExecutionPolicy Bypass -Command "(Get-Command .\scripts\check.ps1).ScriptBlock.ToString() -match 'Java 21 が見つかりません'"` が `True`。BOM を足す前に同じコマンドが `False` になることも確かめ、報告に書く（`False` になるのは、システムロケールが日本語（CP932）である前提） | 手で実行 |
| V-6 ビルドとテストが通る。CRLF のソースの `"""…"""` が LF で読まれる | `scripts\check.ps1` が通る（既存の `MainActivityTest` も通る）。あわせて、一時的なテスト（`"""a⏎b""" == "a\nb"` を確かめるもの。`⏎` はソース上の改行）を足して流す。流す前に、テストのファイル自体が CRLF であることを確かめる（Bash：`file <ファイル>` が `with CRLF line terminators` を出す。AI の編集ツールは LF で書くことがあるため）。V-2 の clone の中で行ってもよい。確かめたら一時的なテストを戻し、コミットしない。結果（通ったか）を報告に書く | 手で実行（ビルドの確認） |
| V-7 中身が改行・BOM・権限・末尾の改行のほかは変わっていない | 2つ目のコミットについて、`git show --stat --summary HEAD` のファイルが「変更するファイル」の表の範囲に収まり、`gradlew` に `mode change 100644 => 100755` が出る。`git diff HEAD~1 HEAD --ignore-cr-at-eol -- docs/spec.md gradlew.bat` が空 | 手で実行 |
| V-8 Linux で `gradlew` が動く | V-2 の clone（Linux かクラウドで行うとき）で `./gradlew --version` が動く。Windows だけで作業するときは、T013 で確かめる旨を報告に書く | 手で実行 |
| V-9 Claude Code が CRLF の書類を読める | V-2 の clone の中で Claude Code を起動して確かめる（今の Windows の作業ツリーは LF のままのことがあり、確かめにならないため）。起動する前に、`git ls-files --eol -- CLAUDE.md AGENTS.md .claude/agents` がすべて `w/crlf` であることを確かめる。`/agents` に planner・reviewer・test-writer・implementer の4つが出る。`AGENTS.md` が読み込まれたかは、`/context` で見るか、新しいセッションで `AGENTS.md` にしか書いていないこと（例：T番号の桁数）を聞いて確かめる。Linux（クラウド）でも確かめられたら、それも報告に書く | 手で実行 |

- テスト担当の手順（新しいテストが失敗することを確かめる）は、このタスクでは当てはまらない。確認したいこと 3 を参照
- 自動テストで確かめられないもの（開発者が行う。任意）
  - Android Studio で新しい `.kt` を作って保存し、右下の表示が `CRLF`・`UTF-8` になる
  - 同じく `scripts/check.ps1` を開き、表示が `UTF-8 with BOM` になる

## 確認したいこと
1. TODO（要確認）作業ツリーの改行を、Linux（クラウド）でも CRLF にしてよいか。`* text=auto eol=crlf` は環境によらず CRLF にする。クラウドで LF にしたいなら、`eol` を書かずに `core.autocrlf` に任せる案になる（その場合、Windows の CRLF は PC の設定しだいになる）
2. TODO（要確認）Markdown の行末の空白を消す設定（案 A）でよいか
3. TODO（要確認）このタスクではテスト担当の手順を飛ばし、実装担当が V-1〜V-9 を確かめる形でよいか（T002 と同じ扱い）
4. TODO（要確認）今の作業ツリー（Windows の PC）を CRLF にそろえ直すか。そろえ直すには、すべてコミットした後に `git rm -r --cached -q .` と `git reset --hard` を実行する。作業ツリーを上書きする操作なので、行うなら開発者が行うか、開発者の承認を得て行いたい。行わなくても index は正しく、ファイルを触ったときや clone し直したときに CRLF になる
5. TODO（要確認）AGENTS.md の「コーディング規約」に、文字コード・改行・BOM の1行を足してよいか（実装担当が変える）
6. TODO（要確認）ktlint が `end_of_line = crlf` と整合するか。計画担当の理解では、ktlint は検査（`ktlintCheck`）で改行の種類を違反にしない。整形（`ktlintFormat`）では `.editorconfig` の `end_of_line` を見て改行を決める。ただし版で違うかもしれず、確かめていない。T002 の確認項目に次を足したい（T002 の計画の直しの案）
   - T002 の V-1（既存のコードで `check.ps1` が通る）で、CRLF の `.kt` が違反にならないこと
   - `ktlintFormat` の後に、`git ls-files --eol -- '*.kt' '*.kts'` で `w/crlf` のままであること（`eol=crlf` があると `git diff` は改行の違いを見ないため、`git diff` では確かめられない）
7. Kotlin のコンパイラが、CRLF のソースの `"""…"""` の中の改行を LF として読むか。このタスクの V-6 で確かめる。TODO（要確認）`\r\n` として読まれた場合、T003 で複数行の本文をテストするときに `"""…"""` を使わず `"1行目\n2行目"` と書く、という決まりを T003 の計画で決めたい
8. V-2 の一時の clone は、リポジトリの外の一時フォルダに作る。場所は `%TEMP%\...` の形で報告と PR に書き、削除は開発者に任せる（削除は開発者が行うため、AI の操作としての承認は不要の見込み）
