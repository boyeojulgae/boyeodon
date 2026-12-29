# Boyeodon の開発に参加する

不具合の報告、提案、プルリクエストを歓迎します。

脆弱性は、Issue に書かずに [SECURITY.md](SECURITY.md) の方法で知らせてください。

## Issue

- **不具合**: 「不具合の報告」のテンプレートで書いてください。Boyeodon のバージョン(画面の下に出ます)と、同じことが Mastodon でも起きるかどうかを書いてもらえると助かります。
- **提案**: 「機能の提案」のテンプレートで書いてください。
- Mastodon にもともとある部分の不具合は、[Mastodon の Issues](https://github.com/mastodon/mastodon/issues) に報告するほうが早く直ります。

## プルリクエスト

### ブランチ

- 開発の中心は `boyeodon` ブランチです。`main` は Mastodon 本家を追いかけるためのブランチなので、ここには出さないでください。
- `boyeodon` ブランチには直接 push できません。必ずプルリクエストを出してください。
- ブランチ名は、内容がわかるように `feature/〜`、`fix/〜`、`docs/〜` のように付けてください。

### Boyeodon の変更は、本家のファイルからなるべく離す

Boyeodon は、Mastodon の新しいバージョンを取り込みながら続けていきます。本家のファイルを大きく書き換えると、取り込むたびに衝突して、追いかけるのが大変になります。

- 新しいコードは、できるだけ Boyeodon 用の場所に置いてください。
  - Ruby: `app/lib/boyeodon/`、`app/services/boyeodon/` など
  - フロントエンド: `app/javascript/boyeodon/`
  - スタイル: `app/javascript/styles/boyeodon/`
  - 文言: `config/boyeodon/locales/`、`app/javascript/boyeodon/locales/`
- 本家のファイルを変える必要があるときは、変更を最小限にして、`# boyeodon:` や `// boyeodon:` のコメントを付けてください。
- 連合(ActivityPub)の送り方は変えないでください。他のサーバーから見たときは、普通の Mastodon と同じに見える必要があります。

### テスト

GitHub Actions で、Mastodon にもともとあるテストとチェックが走ります。すべて通らないとマージできません。

- Ruby: RSpec、RuboCop
- フロントエンド: Vitest、ESLint、TypeScript の型チェック、oxfmt(整形)、Stylelint

新しい機能には、テストを付けてください。開発環境の作り方は [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) にあります。

### 変更履歴

利用者に見える変更は、[docs/boyeodon/CHANGELOG.md](docs/boyeodon/CHANGELOG.md) の一番上(「未リリース」の見出し)に書いてください。

### 翻訳

Boyeodon で追加した文言は、日本語と英語の両方を用意してください。

## リリースの手順(メンテナー向け)

1. `lib/mastodon/version.rb` の `boyeodon` を新しいバージョンにする
2. CHANGELOG の「未リリース」を、バージョンと日付の見出しに変える
3. プルリクエストでマージする
4. `boyeodon` ブランチの最新のコミットに `vX.Y.Z` のタグを付けて、GitHub の Release を作る

### Mastodon の新しいバージョンを取り込む

1. `main` を本家の新しいタグに合わせる
2. `boyeodon` から作業用のブランチを作り、本家のタグをマージする
3. 衝突を解決し、テストを通してから、プルリクエストを出す
4. 取り込んだ Mastodon のバージョンを、README と CHANGELOG に書く

## 行動規範

[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) に従ってください。
