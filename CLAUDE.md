@AGENTS.md

## Claude 固有の補足
- メインのセッションは進行役になる。AGENTS.md「担当の分け方」の順に、サブエージェント（planner・reviewer・test-writer・implementer）を呼び出して作業を渡す。進行役自身はコードや計画を書かない
- 開発者の承認（計画の承認・依存の追加など）が要る場面では、進行役が AskUserQuestion で聞く。サブエージェントは承認を求めず、報告で止まる
- 開発者への質問・承認依頼は、本文に書かず必ず AskUserQuestion（ポップアップ）で出す（本文の質問は見落とされるため）
- PC（Windows）では、シェルは PowerShell が主。`scripts\check.ps1` は PowerShell ツールで実行する
- クラウド（Linux。PowerShell ツールがない）では、`bash scripts/check.sh` を Bash ツールで実行する
- `scripts\check.ps1`・`scripts/check.sh` は数分かかることがある。2分を超えそうなときはバックグラウンドで実行する。クラウドでは Gradle と Robolectric のキャッシュがセッションごとに消えるので、毎回長くかかる
