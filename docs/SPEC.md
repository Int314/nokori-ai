# Nokori AI 仕様書

Oct 31, 2026 · @貴浩

MVP の完成後に、理由・制約・外部の事実だけを残して削った。数値や画面の細部、実装の説明はコードが正。

## 概要

Claude Code と Codex のサブスク使用量（5時間枠・週間枠）を、Mac のメニューバーと iPhone のウィジェットで常に確認できる OSS アプリ。既存の CodexBar は対応サービスが多すぎて見た目が雑多なため、この2サービスに絞り、デザインを最優先にする。

- 対象ユーザー：Claude Code と Codex をサブスク（Pro／Max、Plus／Pro）で使う開発者
- 配布：GitHub で OSS 公開（MIT ライセンス）。iPhone アプリは配布せず各自でビルドする（「決定事項」）
- デザイン：[モック（キャンバス）](https://claude.ai/artifact/PinoUWcGieSqdtt1K9MKV7)が見た目の正。「最初の3案（不採用）」の列は参考にしない
- アプリ名：Nokori AI（「残り」から）
- コピーライト表記：`2026 Nokori AI`（README、Mac アプリの「このアプリについて」、LICENSE の著作権者）。実名・ハンドルは入れない

## やらないこと

- 表示内容の自由なカスタマイズ（書式テンプレート、部品の組み合わせ設定）
- 3つ目以降のサービス対応、複数アカウント
- Claude のモデル別の週間枠 `seven_day_sonnet`／`seven_day_opus` の表示（1モデル限定の `limits[].weekly_scoped` は出す。「決定事項」）
- Mac のデスクトップウィジェット、Apple Watch、ダイナミックアイランド
- 通知（上限が近いときのアラート）、警告色
- 使用履歴のグラフ、コスト（金額）表示
- Windows／Linux 対応

## 配布と署名の制約

- Mac アプリはサンドボックスの外で動く。他アプリのキーチェーンを読み、`codex` を起動するため。そのため Mac App Store では配布できず、Developer ID 署名＋公証で GitHub Releases と Homebrew tap（`Int314/homebrew-tap` の cask `nokori-ai`）から配る。更新は Sparkle に任せる（cask は `auto_updates true`）
- CloudKit を使うため、Developer ID 版にもプロビジョニングプロファイルを埋め込む。Mac の Release は iCloud コンテナを割り当てたプロファイルで手動署名し、書き出しで Developer ID に署名し直す（Xcode にアカウントを入れずに済ませるため）
- 各自でビルドする人はリポジトリのファイルを書き換えず、`scripts/setup.sh` が作る `Config/Local.xcconfig` で自分のチームと識別子に差し替える。iCloud コンテナはチームごとなので、iPhone を使う人は Mac アプリも自分のチームでビルドする。自動更新のフィードは作者のチームで署名した Release にだけ入る

## 画面の決めごと

- ラベルは Claude Code＝**C**、Codex＝**X**（どちらも頭文字が C のため）。片方だけ表示するときもラベルは残す。非表示のサービスは取得もしない
- 色はメニューバーが単色（テンプレート画像）、ポップアップと iPhone は Claude Code＝オレンジ系、Codex＝青系
- 「古いデータ」は最終取得から45分超。再試行の間隔の上限（30分）より長くして、待っているだけの状態を古いと出さない
- Mac は失敗・未ログイン・古いデータのサービスを半透明の「–」にする。iPhone は古くても数値を残したまま半透明にする
- iPhone アプリの「◯分前のデータ」はいちばん新しい取得の時刻。使っていないサービスは30分ごとの取得なので、古い方を出すと止まって見える
- iPhone でデータが古いとき、Mac がそのサービスの取得に失敗していれば Mac での対処を出し、そうでなければ「Mac から新しいデータが届いていません」と出す。多くは Mac のスリープかアプリの停止で、通信の問題に見えやすいため。新しいデータの裏の一時的な失敗は出さない
- 使用率のバーは使った分が伸びる（公式の設定画面と同じ向き）。週間のリセットは必ず1週間以内なので、日付ではなく曜日で出す
- 5時間枠の「未使用」は使用率0%で決める。Codex は未使用でもリセット時刻を返すため、時刻の有無では決めない
- iPhone アプリは全部の枠を見比べられるよう、リングではなくバーで並べる。取得は行わず、表示するサービスは Mac の設定に従う
- ウィジェットのリセットは時刻ではなく残り時間で出す。ロック画面・長方形はサービスごとの残り時間を並べる幅がないので出さない
- ホーム画面を「色合い」「クリア」にすると iOS は色を捨てて不透明度だけを残す。トラックを不透明にすると塗りと同じ白になり満タンに見えるので、この表示のときだけトラックを半透明にする。スタンバイの夜間の赤一色も同じ扱いで見分けられる
- 初回起動時のログイン判定は、項目の有無と属性だけを見て中身は読まない（許可ダイアログを出さないため）

## データ取得

取得は Mac アプリだけが行い、Claude アプリ・Claude Code・Codex が Mac に保存しているログイン情報を読み取り専用で使う。どちらの取得先も変わり得るので、取得部分は `Fetcher` で差し替えられるようにしてある。取得が壊れたら、CodexBar の `docs/claude.md`・`docs/codex.md` と実装を見る（2026-10-31 時点で手順を確認したのはここ）。

### Claude Code

- 使用量エンドポイント（`GET https://api.anthropic.com/api/oauth/usage`、`anthropic-beta: oauth-2025-04-20`）は非公開。トークンに `user:profile` の権限が要り、`claude setup-token` で作ったトークンでは取れない
- Claude Code を名乗らない（User-Agent は `NokoriAI/<版>`）。使用量エンドポイントはトークン単位で429になりやすいので、`Retry-After` まで待ち、呼ぶ回数を減らす
- 認証情報に `claudeAiOauth` がなく MCP の認証情報（`mcpOAuth`）しかないことがある（Claude Code 2.1系）。この場合は未ログイン扱い
- Claude Code はキーチェーン項目 `Claude Code-credentials` を定期的に作り直し、そのたびに「常に許可」が消える。Claude Code はこの項目を `/usr/bin/security` で書くので、アクセス制御リストが `security` を許していればそれで読む（作り直しても許可が残る）。`security` にはダイアログを出さない指定が効かないので、リストで確かめてから起動し、3秒で打ち切る
- 自動更新では許可ダイアログを出さない。出してよいのはユーザーが今すぐ更新か再試行を押したときだけ。読めなかったとき、前に読めたあとで項目が作り直されていれば「Claude Code の更新で許可が外れた」、そうでなければ「許可が必要」と出し分ける
- Claude アプリ連携は明示的に選んだときだけ使う。Cookies を読み取り専用で開いて `claude.ai` のセッションを復号し、ブラウザや CLI の別アカウントにはフォールバックしない。取得先（`claude.ai/api/organizations` と `/usage`）も非公開。組織が複数なら `lastActiveOrg` に従い、特定できなければ取得しない。403 は Cloudflare の確認画面のこともあるので未ログインと決めつけない

### Codex

- `codex app-server` の `account/rateLimits/read` は [App Server](https://learn.chatgpt.com/docs/app-server) の公式ドキュメントにある（2026-11-03 時点。実験的な機能の扱いではない）。`codex -s read-only -a never app-server` で起動し、モデルの実行は一切しない
- メッセージは1行1JSON（`jsonrpc` フィールドなし）。`id` のない行は通知。応答の実例は `Packages/UsageCore/Tests/UsageCoreTests/Fixtures/`
- 枠は並び順ではなく `windowDurationMins` で決める（5時間＝300、週間＝10080）。それ以外の長さ（Free プランの30日枠など）は捨てる。`apiKey` ログインは未ログイン扱い
- メニューバーアプリはターミナルの PATH を引き継がないので、`codex` は既知の場所を探す。npm 版の `codex` は node のスクリプトなので、起動時の PATH に node の場所も足す
- CodexBar は `~/.codex/auth.json` のトークンで `chatgpt.com/backend-api/wham/usage` を直接呼ぶが、このアプリはトークンの更新を codex 自身に任せられる `app-server` を使う

### 取得のルール

- トークンの更新（リフレッシュ）はしない。リフレッシュトークンは使い捨てで、外で使うと Claude Code がログアウトする
- Claude Code 連携の期限切れ（約8時間）は、Claude Code 自身に更新させる（`claude` を空のフォルダで端末つきで起動し、キーチェーンが書き換わるのを待って終える）。デスクトップアプリはキーチェーンを更新しないため、デスクトップだけで使う日もこれで続けて取れる。CodexBar も同じ方式
- 認証情報はメモリ上でだけ使い、ファイル・ログ・同期データに書かない
- 片方の失敗がもう片方の表示に影響しないよう、サービスごとに独立して取得・エラー管理する
- 週間枠のリセット日時が前の週の終わる前に1時間以上ずれて返ってきたら、次の取得でも同じになるまで前の値を出す。サーバーが一時的に違う値を返すことがあるため
- 使っていない間も止めずに間隔を延ばして取る（ほかの端末や Web での利用も同じ枠に入るため）。「使っている」は会話記録のフォルダ（Claude Code は `~/.claude/projects`、Codex は `~/.codex/sessions`）の変更を FSEvents で知ったとき。中身は読まない。デスクトップアプリの Code タブも同じ場所に書く

## iPhone への同期

Mac が取得した使用量（`UsageSnapshot`）だけを iCloud（CloudKit のプライベート DB）に書き、iPhone は読むだけ。トークンなどの認証情報は Mac の外に一切出さない。

- レコードはカスタムゾーンに置く。`CKDatabaseSubscription` はカスタムゾーンの変更しか通知しないため
- 取得に失敗したらスナップショットは書かず、最新の失敗理由だけを書く。iPhone は最後に成功したデータを出し、古いときだけ理由を出す
- 複数の Mac があるので、手元より `fetchedAt` が新しいときだけ上書きする
- iOS がウィジェットの更新回数を制限するため、表示は15〜30分ほど遅れることがある
- 配布版は CloudKit の本番環境を使い、型や項目を自動で作らない。レコードを変えたら配布の前に CloudKit Console で本番へ反映する

## 注意点

- **非公式API**：Claude Code の使用量の取得は公開された API ではなく、予告なく変わり得る（Codex は公式の `app-server` を使う）。README にも明記する
- **セキュリティ**：認証情報は読み取り専用で、メモリ上でのみ扱う。同期データ・ログ・クラッシュレポートに含めない。キーチェーンの許可ダイアログが出る理由と、Claude Code の更新後にもう一度出ることがある理由は README で説明する
- **商標**：Anthropic と OpenAI の公式ロゴは使わない（Anthropic は事前許可が必要、OpenAI は改変や色付けを禁止）。画面内でサービス名を文字で書くのは可。アプリ名・アイコンに「Claude」「Codex」やそれに似た図形を入れない。README に「Anthropic および OpenAI とは無関係」と書く（参考：[Anthropic Trademark Guidelines](https://www.anthropic.com/legal/trademark-guidelines)、[OpenAI Brand Guidelines](https://openai.com/brand/)）
- **ライセンス**：MIT。CodexBar（MIT）のコードを流用したら、該当ファイルと README に著作権表示とライセンスを残す

## 決定事項

- **アプリ名**：Nokori AI。2026-10-31 時点で GitHub に同名のリポジトリはなく、`nokori.ai` は取得済み
- **Claude Code の取得方法**：OAuth の使用量エンドポイント。`claude /usage` の出力を読む代替は入れない
- **モデル別の週間枠**：`limits[].weekly_scoped`（1モデル限定の枠。2026-11-01 時点は Fable）だけを、ポップアップと iPhone アプリに「Fable のみ」（Claude の設定画面と同じ表記）の行で出し（均等ペースは出さない）、「一番危ない枠だけ」の比較に入れる。ほかのメニューバー表示とウィジェットには出さない。モデル名は応答の `display_name` を使い決め打ちしない。期間限定で入れ替わるため、形の合わない項目は読み飛ばして取得全体は失敗させない（2026-11-01）
- **ロック画面・円形ウィジェット**：サービスごとに1つ置く形
- **iPhone アプリの配布**：App Store にも TestFlight の公開リンクにも出さず、使いたい開発者が各自でビルドする（2026-11-03）。一度出した審査は取り下げた。作者は TestFlight の内部テストで使う（ビルドは90日で切れる）
