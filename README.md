<p align="center">
  <img src="./app/javascript/images/preview.png" alt="Boyeodon" width="600" />
</p>

# Boyeodon

**Boyeodon** は、[Mastodon](https://github.com/mastodon/mastodon) をもとにしたフォークです。小さなサーバーをひとりや少人数で運用する人のために、「ここだけはこうなってほしい」という機能を足しています。

連合(ActivityPub)の仕組みはそのままなので、他の Mastodon や Misskey から見れば普通の Mastodon サーバーで、今までのスマホのアプリもそのまま使えます。Boyeodon の機能は、対応したアプリから使えるように API を足しているだけです([アプリ向けの API](docs/boyeodon/API.md))。

_Boyeodon is a Mastodon fork for small, self-run servers. It stays fully compatible with Mastodon apps and the fediverse. The documentation is in Japanese for now._

## 現在のバージョン

| Boyeodon | もとにした Mastodon | API で名乗るバージョン |
| -------- | ------------------- | ---------------------- |
| v1.0.2   | 5.0.4               | `5.0.4+boyeodon.1.0.2` |

API やアプリには Mastodon 5.0.4 として見せ、画面の下に「Boyeodon v1.0.2」と表示します。変更履歴は [CHANGELOG](docs/boyeodon/CHANGELOG.md) にあります。

## Mastodon との違い

|                              | Mastodon                         | Boyeodon                                                            |
| ---------------------------- | -------------------------------- | ------------------------------------------------------------------- |
| Misskey の絵文字リアクション | ただの「お気に入り」になる       | 絵文字のまま、通知と投稿の下に出る。アプリから送れる                |
| 自分の投稿の全文検索         | Elasticsearch が必要             | Elasticsearch なしでできる                                          |
| サーバーの状態               | 管理画面にはない                 | 管理者のサイドバーに、1秒ごとに更新するパネル。アプリからも見られる |
| 他のサーバーの画像の保存     | 元の形式のまま                   | WebP に変換して保存できる(設定で切り替え)                           |
| 上級者 UI(deck)              | 投稿を開くと画面ごと横にスライド | 4列が画面にぴったり収まり、投稿は右から重ねて表示                   |
| 見た目                       | 紫                               | ティール(明るいテーマと暗いテーマ)                                  |

それぞれの機能のくわしい説明は [CHANGELOG](docs/boyeodon/CHANGELOG.md) を見てください。

## 導入する

- 新しくサーバーを立てる場合も、今の Mastodon 5.0.x から乗り換える場合も、[導入とアップデートの手順](docs/boyeodon/INSTALL.md) を見てください。
- 基本的な部分(PostgreSQL、Redis、nginx など)は、[Mastodon の公式ドキュメント](https://docs.joinmastodon.org/admin/install/) と同じです。

## 開発に参加する

不具合の報告、提案、プルリクエストを歓迎します。始める前に [CONTRIBUTING.md](CONTRIBUTING.md) を読んでください。開発環境の作り方は Mastodon と同じで、[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) にあります。

**脆弱性を見つけた場合は、Issue に書かずに** [SECURITY.md](SECURITY.md) の方法で非公開で知らせてください。

## ライセンス

Boyeodon は Mastodon と同じく [GNU Affero General Public License v3.0](LICENSE) で公開しています。

Copyright (c) 2016-2026 Eugen Rochko (+ [`mastodon authors`](AUTHORS.md))
Boyeodon の変更部分: Copyright (c) 2026 Boyeodon contributors

AGPL では、サーバーを公開して運用する人は、利用者に**動いているソースコードへのリンク**を示す必要があります。Boyeodon は画面の下の「ソースコード」から、このリポジトリの該当バージョンへリンクします([導入の手順](docs/boyeodon/INSTALL.md#ソースコードのリンク) を参照)。自分で改造した場合は、改造したソースを公開する必要があります。
