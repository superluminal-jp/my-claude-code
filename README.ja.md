# my-claude-code

Claude Code のユーザーレベル設定を Git で管理するリポジトリです。すべてのプロジェクトに適用される `CLAUDE.md` 1 本、ルール 4 本、サブエージェント 1 本、スキル 1 本を置き、`bash install.sh` で `~/.claude/` にコピーします。あわせて、プラグイン `writing-check` を `harness/plugins/` に置いています。こちらは Claude Code のプラグイン用コマンドで、ユーザースコープにインストールします。

English: [README.md](README.md)

## インストール

```sh
git clone git@github.com:superluminal-jp/my-claude-code.git
cd my-claude-code
bash install.sh
```

インストールに必要なものは Bash だけです。検査の実行には Python 3 も必要です。インストール後に Claude Code の新しいセッションを開始し、`/context` または `/memory` でファイルが読み込まれたことを確認してください。

`install.sh` は `~/.claude/` の下の 4 つのパスを、`harness/` と完全に一致するように置き換えます。

| パス | 動作 |
|---|---|
| `CLAUDE.md` | 置き換える |
| `rules/` | 置き換える。ここで削除したルールはインストール先からも消える |
| `agents/` | 置き換える。ここで削除したエージェントはインストール先からも消える |
| `skills/` | 置き換える。ここで削除したスキルも、別の方法で置いたスキルも、インストール先から消える。ただし、Claude デスクトップアプリが claude.ai から同期したスキルを置く `skills/synced/` は、そのまま残す |

`~/.claude/` のそれ以外には触れません。`settings.json` と `commands/` も対象外で、権限、サンドボックス、フック、プラグイン、MCP サーバーは `install.sh` では管理しません。ユーザーレベルのスキルは、すべて `harness/skills/` に置きます。`~/.claude/skills/` に手で置いたスキルは、次のインストールで消えます。このリポジトリのプラグインは `writing-check` だけで、[`writing-check` プラグイン](#writing-check-プラグイン)に書いたとおり、Claude Code のプラグイン用コマンドでインストールします。別のディレクトリにインストールするには `CLAUDE_CONFIG_DIR` を指定します。

この 4 つのパスに自分のファイルがすでにある場合は、上書きされるので先にバックアップしてください。このリポジトリの以前の版は、`~/.claude/commands/` へのコマンドのインストール、`~/.claude/settings.json` へのキーのマージ（モデル、権限、サンドボックス、フック、MCP サーバーの一覧）、プラグインのインストールも行っていました。この版はそれらを削除しません。不要なものは自分で削除してください。特に、削除済みのスキルの下のスクリプトを呼ぶ `settings.json` のフックは、何もせずに終わります。

## `harness/` の内容

| 種類 | 読み込まれるとき | ここでの用途 |
|---|---|---|
| `CLAUDE.md` | 毎セッション | 作業の取り決め。始める前に決めること、進め方、報告前に確かめること |
| ルール | 毎セッション | 伝え方、安全、委任に関する常時の習慣と、従う標準の指定 |
| サブエージェント | 委任されたとき、独自のコンテキストで | 出力が長い作業や、独立性が必要な作業をメインの会話から切り離す |
| スキル | 作業がスキルの説明に合ったとき、または `/名前` で呼び出したとき | 名前のある標準が扱っていない手順を、必要なファイルと一緒に持つ |
| プラグイン | `claude plugin install` でインストールした後、毎セッション。`install.sh` はコピーしない | プロンプトのたびに文章のルールを Claude に再提示するフック |

### 方針: 標準は名前を挙げる

このハーネスは、独自の指示を書く代わりに、確立された標準の名前を挙げます。Claude は PEP 8、Conventional Commits、C4 モデルを既に知っているので、ルールにはどの標準を使うかと、どの標準にも書かれていないことだけを書きます。名前だけでは見過ごされやすいので、毎回の作業や回答に関わる標準の行には、どの場面で使うか、標準のどの部分か、そこに何が書いてあるかも書きます。標準が述べていないことを、その標準の内容として書くことはしません。より具体的な指示は、同じ誤りを 2 回見たときに足します。毎セッション読み込まれる文章はコンテキストを使うので、検査は `CLAUDE.md` と各ルールを Claude Code のドキュメントが示す大きさ（2026-12-20 に確認）に収めます。`CLAUDE.md` は 200 行未満、各ファイルは 40,000 文字未満で、後者は 200K のコンテキストウィンドウで `/status` が警告を出し始める大きさです。

### ルール

| ルール | 内容 |
|---|---|
| `communication.md` | 会話を見ていない読み手に向けて書く。複数の手順からなる作業では、先に方法と手順を挙げ、各回答がどの手順にあるかを示す。名前のある手法、標準、フレームワークで考えを決めた回答は、末尾の 1 行でその名前と、それで何を決めたかを示す |
| `delegation.md` | 委任ごとに選ぶモデル（タスクに十分な、いちばん軽いもの）、サブエージェントに求める証拠、使うエージェント、報告をどこまで信頼するか |
| `safety.md` | 承認の求め方と承認の範囲、元に戻せる進め方、秘密情報・個人情報の扱い、サンドボックスに止められたときの対応 |
| `standards.md` | プロジェクトが決めていない場合に従う確立された標準。先頭に、毎回の作業（1 つの変更に含める範囲、既存のコード、テスト、文書、影響の大きい操作の承認、外部の内容、委任）と毎回の回答と文書（既定の構成は Minto のピラミッド、IMRaD、またはその組み合わせで、リポジトリ内の文書も、その種類に固有の型がなければ同じ。ほかに用語、代名詞、リストと表、言葉づかい、事実と判断の区別）の標準を置き、各行に、どの場面で使うかと標準が述べる内容を書く。続いて主題別の標準（コード、ダッシュボード、API、クラウドと AI、セキュリティ、文書、問題の定義、原因の究明、対立する説明の比較、研究と実験、選択肢の比較と決定、Git と GitHub）、表にないものは扱う内容に合わせて調べる国際標準・ベストプラクティス・フレームワーク、作業に関係するが依頼の範囲を超える標準や広く受け入れられている研究の提案、およびどの標準にもない少数の事実 |

### サブエージェント

| サブエージェント | ツール | 用途 |
|---|---|---|
| `independent-reviewer` | Read、Grep、Glob | 作成者の推論を見ずに、ファイルだけからレビューする |

検索、検査の実行、一般的な委任作業には、Claude Code 組み込みの `Explore` と `general-purpose` エージェントを使い、`rules/standards.md` と `rules/delegation.md` に沿って依頼します。独自のサブエージェントは、ツールの制限そのものが役に立つ場合だけ残しています。レビュー用のエージェントは、編集もコマンド実行もできません。

## `writing-check` プラグイン

`harness/plugins/writing-check/` は、プロンプトの送信時に文章のルールを Claude に再提示する Claude Code のプラグインです。Claude Code が `reminder.md` をそのターンのコンテキストに加え、Claude は回答が表示される前に、下書きをインストール済みのルールに照らして確認します。再提示するのは、文章だけから判定できることです。

| ルールまたは出典 | 再提示すること |
|---|---|
| `rules/communication.md` | 末尾の方法の行 |
| `rules/standards.md` | Minto のピラミッド、IMRaD、またはその組み合わせによる構成、略語と新しい用語の初出での定義、指す先があいまいな代名詞を使わないこと、番号付きリストと表の使い分け、慣用句や俗語を使わないこと、事実と判断の区別。文章の言語と種類に対応する標準。根拠として挙げた標準に、節や基準の番号が付いていること。作業に関係するが依頼の範囲を超える標準、ベストプラクティス、フレームワーク、広く受け入れられている研究を提案していること |
| `rules/safety.md` | 秘密情報の値や個人情報が文章に含まれていないこと。承認を求めるときに、対象、効果、元に戻す方法を示していること |
| `reminder.md` 自身 | その言語を母語とする書き手が丁寧に書いたように読め、翻訳調がないこと。会話から判断した作業の分野に合った言葉づかい |

ルールのうち、Claude の作業の進め方に関する部分（操作の前の承認、委任、検証）は再提示しません。

### プラグインのインストール

```sh
claude plugin marketplace add /path/to/my-claude-code
claude plugin install writing-check@local-harness --scope user
```

`bash install.sh` を実行すると、チェックアウトのパスを埋めた形でこの 2 つのコマンドが表示されます。ユーザースコープでインストールすると、プラグインはユーザーレベルの設定の一部になります。`install.sh` がコピーするファイルと同じく、すべてのプロジェクトで有効です。

プラグインの実行には Python 3 が必要です。Claude Code はこのチェックアウトにあるファイルをそのまま読みます。編集した内容は、次のセッションか `/reload-plugins` の後に有効になり、再インストールは不要です。`install.sh` はプラグインをコピーしません。`~/.claude/plugins/` は、Claude Code 自身がインストール済みプラグインの記録を置く場所だからです。削除するには `claude plugin uninstall writing-check@local-harness` を実行します。

### 仕組み

| フック | 型 | 動作 |
|---|---|---|
| `UserPromptSubmit` | command | `scripts/remind.py` が `reminder.md` をフックの出力の `additionalContext` として出力し、Claude Code がそれをそのターンのコンテキストに加える。モデルは呼ばない |

- **再提示は短く、独自の基準を持ちません。** `reminder.md` はプロンプトのたびに読まれるので、各要求を短い語句で挙げます。このリポジトリ独自の文字数の上限はありません。テストが確認するのは、フックが加えるコンテキストに Claude Code が設けている上限の 10,000 文字だけです。この上限を超えると、Claude Code は本文の代わりにファイルのパスとプレビューを渡します。内容は、ルールのファイル名と、文章に表れる要求の一覧です。基準を変えるときはルールを変え、`reminder.md` は挙げる項目の一覧が変わるときだけ変えます。`harness/rules/` にないルールのファイルを挙げると、テストが失敗します。
- **失敗してもプロンプトを妨げません。** `reminder.md` を読めないとき、スクリプトは何も出力しません。終了コードは常に 0 です。
- **指針であって検査ではありません。** 再提示は Claude が読む文章であり、保証ではありません。書き終えた回答を検査する仕組みはありません。

## 意図的に含めていないもの

- **`settings.json`。** `/config` を使うか、`~/.claude/settings.json` を直接編集して管理してください。
- **名前のある標準のためのスキル。** このリポジトリが以前スキルとして持っていた手順は、どれも名前のある標準かフレームワークだったので、いまは `rules/standards.md` の 1 行になっています。スキルは、どの標準にもない手順にだけ置きます。いまは `create-presentation` だけです。
- **仕様策定と開発プロセスのワークフロー。** Spec Kit と AI-DLC は、使うプロジェクトごとに導入します。このハーネスはプロジェクト側のワークフローに従い、同じ内容を重ねて持ちません。
- **強制。** `CLAUDE.md` とルールの指示は Claude が読む指針であり、保証ではありません。例外なく守らせたいことは、権限設定またはフックに置きます。`writing-check` プラグインはここに置いている唯一のフックで、ルールを再提示するものであり、回答を検査するものではありません。

## `create-presentation` スキル

`harness/skills/create-presentation/` は、デジタル庁デザインシステム（DADS）の HTML コンポーネントを使って、説明資料を HTML で書くスキルです。形式は 2 つで、スライド（16:9 の固定画面。1 枚が 1 画面、PDF の 1 ページになる）と、縦にスクロールして読むページです。Claude は、こうした資料を頼まれたときにスキルを読みます。`/create-presentation` で直接呼び出すこともできます。

| スキルの中身 | 内容 |
|---|---|
| `SKILL.md` | 手順、資料を壊さないための決めごと、スライドのレイアウト |
| `references/components.md` | DADS の各コンポーネントが、スライド、ページ、どちらにも向かない、のどれに当たるか |
| `assets/base/` | DADS にない要素。スライドの画面、段組み、パネル、コードブロック、樹形図と、章の名前から目次、章の扉、各スライドの柱を作るスクリプトと、分類の表示（機密性N情報と、取り扱いの範囲または「公開情報」などのラベル）を出し、決めることの表のチェックをブラウザに保存するスクリプト |
| `assets/templates/` | すべてのパターンを示した、スライドとページのひな形 |
| `assets/dads/` | DADS のコンポーネントのうち、どちらかの形式で使えるものの写し。1 つのタグの版から、ライセンス、`global.css`、各コンポーネントの CSS、サンプル HTML、スクリプトを持つ |
| `scripts/copy-dads.sh` | 資料が使う DADS のファイルを、プロジェクトにコピーする |
| `scripts/check.cjs` | 資料をヘッドレスブラウザで開き、欠けている内容を報告する |

- **プロジェクトに書き込むもの。** `presentation/` だけです。中身は、土台のコピー、資料、資料が使う DADS のファイル（数十KB）と DADS のライセンスを入れた `dads/` です。DADS のクローンは作らず、資料は単独で開くことも、他人に渡すこともできます。
- **外部への接続。** 資料を作るときには接続しません。ひな形は、DADS のサンプルと同じく Google Fonts から Noto Sans JP を読み込みます。スキルは、プロジェクトで最初に実行する前にこのことを伝えます。
- **検査には Node.js と、Chromium を含む Playwright が必要です。** ない場合、スキルは資料を検査していないと報告します。自分では何もインストールしません。
- **DADS の別の版に移るとき。** `bash scripts/vendor-dads.sh <タグ>` が、そのタグから `assets/dads/` を作り直し、`SOURCE`（タグとコミット）と `SHA256SUMS` を書きます。ファイルが `SHA256SUMS` と違うと、`tests/run.sh` が失敗します。結果をコミットし、`presentation/` に `copy-dads.sh` を実行し、ブラウザでの検査を実行します。
- **限界。** 検査が見つけるのは、スライドからはみ出した内容、スクロールが必要な樹形図、章が 1 つもない目次、名前のない章の扉、表示されていないか 1〜3 以外の段階を指定した分類の表示、横にスクロールするページ、読み込めなかったローカルのファイル、スクリプトのエラーです。見た目の良し悪しは判定しません。実行を確認したブラウザは Chromium だけです。

[presentation/](presentation/README.md) は、このリポジトリ自身がこのスキルを使った結果で、このリポジトリを題材にした試作のスライドとページです。その `base/` と `dads/` はスキルが作るコピーです。`base/` がスキルの `assets/` と違うとき、または HTML が存在しないファイルを読み込んでいるときに、`tests/run.sh` が失敗します。

## 開発

```sh
bash tests/run.sh
```

`harness/` のすべてのファイルを Claude Code が読む形式（front matter のフィールド、必須のフィールド、毎セッション読み込まれる分量）に照らして検査し、`writing-check` プラグインのテストを実行し、`create-presentation` スキルを `presentation/` に照らして検査し、一時ディレクトリに対して `install.sh` を実行します。CI も同じコマンドを Ubuntu と macOS で実行します。

`claude plugin validate . --strict` と `claude plugin validate harness/plugins/writing-check --strict` は、プラグインのマニフェストを検査します。この 2 つは Claude Code が必要で、`tests/run.sh` と CI には含めていません。`create-presentation` スキルの `scripts/check.cjs` もブラウザが必要なので、含めていません。

`harness/` を編集し、検査を実行し、`bash install.sh` を実行してから、新しいセッションで変更を使います。このリポジトリの規約は [CLAUDE.md](CLAUDE.md) にあります。

## 設計の根拠

構成は、2026-11-21 に読んだ Claude Code のドキュメントに従っています。

- [Memory: CLAUDE.md とルール](https://code.claude.com/docs/en/memory) - `CLAUDE.md` は 200 行未満にする。`paths` のないルールは毎セッション読み込まれる。
- [Subagents](https://code.claude.com/docs/en/sub-agents) - 独自のサブエージェントは、コンテキストの分離か、ツールを制限した専門の役割のために作る。
- [Best practices](https://code.claude.com/docs/en/best-practices) と [Extending Claude Code](https://code.claude.com/docs/en/features-overview) - どの仕組みを何に使うか。ガードレールはフックに置く。
- [Hooks](https://code.claude.com/docs/en/hooks) と [Plugins](https://code.claude.com/docs/en/plugins)（2026-11-24 に読んだもの） - ローカルのマーケットプレイスからその場で読まれるプラグイン。フックが加えるコンテキストの上限 10,000 文字（Hooks の「JSON output」、2026-12-20 に読んだもの）。
- [Skills](https://code.claude.com/docs/en/skills)（2026-11-25 に読んだもの） - スキルの本文の `${CLAUDE_SKILL_DIR}` は、そのスキルのディレクトリに置き換えられる。同じ日に読んだ [Plugins reference](https://code.claude.com/docs/en/plugins/plugins-reference) によると、プラグインは `CLAUDE.md` もルールも持てない。そのため、ここではプラグインをフックにだけ使う。
- [Skill authoring best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices) - Claude がまだ知らないことだけを足す。
- [Prompting best practices](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices) - すべきことを書き、理由を説明し、強調表現を避ける。
