# Nokori AI

Claude Code と Codex のサブスク使用量を Mac のメニューバーと iPhone のウィジェットで見る OSS アプリ。仕様や画面を変えるときは、理由と制約を `docs/SPEC.md`、見た目をそこから辿るモックで確かめる。

- テストは `scripts/test.sh`（Xcode のプロジェクトの作り直し、`swift test`、Mac のテスト、`scripts/check-rules.sh`）
- 応答の解釈とロジックは `Packages/UsageCore` に置く。Mac の `Fetchers/` はキーチェーン・HTTP・プロセスの入出力だけ
- 認証情報（Claude のトークン、Codex の auth.json）はログ・ファイル・同期データに出さない。実応答から作るフィクスチャはアカウント ID も伏せる
- トークンを更新（リフレッシュ）せず、`~/.codex/auth.json` と Claude Code のキーチェーン項目に書き込まない（リフレッシュトークンは使い捨てで、外で使うと Claude Code がログアウトする）。期限切れは `claude` を起動して本人に更新させる（`ClaudeCLI`）
- 画面の文言は String Catalog に集める（英語が元、日本語訳を入れる）。xcodebuild では catalog に入らないので、ビルド後に `scripts/sync-strings.sh [Mac|iOS|iOSWidgets]`
- アイコンに「Claude」「Codex」に似た図形を入れない（商標。`docs/SPEC.md`「注意点」）
