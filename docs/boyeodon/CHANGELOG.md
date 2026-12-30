# Boyeodon の変更履歴

Boyeodon のバージョンは [Semantic Versioning](https://semver.org/lang/ja/) に従います。もとにした Mastodon のバージョンが変わっても、Boyeodon 側に互換性のない変更がなければ、Boyeodon のメジャーバージョンは上げません。

Mastodon 本体の変更は [CHANGELOG.md](../../CHANGELOG.md) を見てください。

## [未リリース]

## [1.0.2] - 2026-12-30

Brings in Mastodon 5.0.1 to 5.0.4, which include several security fixes. Updating is strongly recommended.

### Security

From Mastodon 5.0.1–5.0.4:

- FEP-8b32 EdDSA proof bypass (high, GHSA-g9cx-w6x4-9hmq).
- LDAP and PAM sign-in could bypass WebAuthn two-factor authentication and other checks (high, GHSA-32f6-v6fv-7vfh).
- Canonical email blocks did not normalize domain names (moderate, GHSA-w3cq-4mh9-vh4c).
- A denial-of-service through search index ingestion.
- An open redirect (low, GHSA-38fc-4fgh-83hr).
- Updated the gems with published security advisories that Mastodon 5.0.4 still ships: action_text-trix, bootsnap, crass, css_parser, jwt, nokogiri, omniauth, premailer, rdoc, rubyzip and simplecov.
- Updated dependencies. Mastodon 5.0.4 also moves its containers to Node.js 26.15.1 for a critical Node.js vulnerability; if your server runs Node.js 26, update it to 26.15.1 or later.

### Changed

- The version is now `5.0.4+boyeodon.1.0.2`.
- Emoji reactions under posts keep working with Mastodon 5.0.3's new content-warning wrapper.

### Upgrading

No database migrations. Install the dependencies, recompile the assets and restart, as described in [INSTALL.md](INSTALL.md#boyeodon-をアップデートする). See Mastodon's own [CHANGELOG](../../CHANGELOG.md) for every upstream fix.

## [1.0.1] - 2026-12-29

もとにした Mastodon: **5.0.0**

アプリ(iOS アプリなど)から Boyeodon の機能を使えるようにするリリースです。Web の画面は変わりません。使い方は [アプリ向けの API](API.md) にあります。

### 追加

- **アプリから絵文字リアクションを送る API**(`POST /api/v1/statuses/:id/react`)
  - Unicode の絵文字か、自分のサーバーのカスタム絵文字を送れます。
  - Misskey と同じ形の「いいね」として配送するので、Misskey では絵文字のリアクションとして、Mastodon などではお気に入りとして届きます。
  - リアクションは1つの投稿に1人1つです。別の絵文字を送ると置き換わります。取り消しは、今までの「お気に入りの取り消し」と同じです。
  - Web の画面からリアクションを送る機能は、まだありません。
- 投稿の JSON に、自分が付けたリアクション(`my_reaction`)を入れました。
- **サーバーの状態の API に、1分あたりに処理したジョブの数**(`sidekiq.processed_per_minute`)を足しました。

### 変更

- バージョンを `5.0.0+boyeodon.1.0.1` と名乗るようにしました。

## [1.0.0] - 2026-12-29

もとにした Mastodon: **5.0.0**

最初の公開リリースです。

### 追加

- **Misskey の絵文字リアクションの表示**
  - Misskey などから届いた「いいね」に付いている絵文字を保存し、通知と投稿の下に、絵文字ごとの数で表示します。
  - こちらから絵文字リアクションを送る機能はありません。
  - 導入する前に届いていたリアクションは、星(お気に入り)のままです。
- **Elasticsearch なしでの、自分の投稿の全文検索**
  - Elasticsearch(OpenSearch)を動かしていないサーバーでも、検索欄から自分の投稿を全文検索できます。PostgreSQL に直接問い合わせます。
- **管理者向けの「サーバーの状態」パネル**
  - 管理者のサイドバーに、時計、CPU とメモリの使用率、ディスクの使用量、データベースと Redis のサイズ、待機中のジョブの数を表示します。1秒ごとに更新します。
  - CPU とメモリを読むには、systemd の設定の追加が必要です([導入の手順](INSTALL.md#サーバーの状態パネルの設定) を参照)。
- **画像の WebP 保存**(`BOYEODON_WEBP`)
  - JPEG と PNG の静止画を WebP に変換して保存し、オブジェクトストレージの容量を節約します。
  - `remote` は他のサーバーから取り込んだ画像だけ、`all` は自分のサーバーの利用者がアップロードした画像も変換します。標準は `off`(変換しない)です。
- **上級者 UI(deck)の改善**
  - 1列の幅を、画面の幅の4分の1にしました。どの画面の幅でも、4列がちょうど収まります(1列の最小は300px)。
  - 投稿やプロフィールなどを開くと、画面を横にスライドさせずに、右端に重ねて表示します。`Esc` キーか、左上の戻るボタンで閉じます。
  - 何も開いていないときの、空の列(「投稿やその他のページがこのカラムに表示されます」)をなくしました。
- **Boyeodon のブランディング**
  - ロゴ、ティールのテーマ(明るいテーマと暗いテーマ)、標準のファビコンとサムネイル、画面の一部の表記。

### 変更

- バージョンを `5.0.0+boyeodon.1.0.0` と名乗るようにしました。API やアプリには Mastodon 5.0.0 として見え、画面の下には「Boyeodon v1.0.0 (Mastodon 5.0.0)」と表示します。

[1.0.1]: https://github.com/boyeojulgae/boyeodon/releases/tag/v1.0.1
[1.0.0]: https://github.com/boyeojulgae/boyeodon/releases/tag/v1.0.0
