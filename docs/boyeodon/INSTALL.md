# Boyeodon の導入とアップデート

Boyeodon は Mastodon のフォークなので、必要なもの(Ruby、Node.js、PostgreSQL、Redis、nginx など)と基本の手順は、もとにした Mastodon のバージョンと同じです。ここでは、Mastodon と違うところだけを書きます。

| Boyeodon | もとにした Mastodon | 必要なもの                                               |
| -------- | ------------------- | -------------------------------------------------------- |
| v1.0.0   | 5.0.0               | Ruby 4.0、Node.js 24、PostgreSQL 14 以上、Redis 7.2 以上 |
| v1.0.2   | 5.0.4               | Ruby 4.0、Node.js 24、PostgreSQL 14 以上、Redis 7.2 以上 |

## 新しくサーバーを立てる

[Mastodon の公式のインストール手順](https://docs.joinmastodon.org/admin/install/) に従います。違うのは、ソースを取ってくるところだけです。

```bash
git clone https://github.com/boyeojulgae/boyeodon.git live && cd live
git checkout v1.0.0
```

そのあとの `bundle install`、`yarn install`、`RAILS_ENV=production bin/rails mastodon:setup` などは、公式の手順のとおりです。続けて、下の「[Boyeodon の設定](#boyeodon-の設定)」を行ってください。

## Mastodon 5.0.x から乗り換える

すでに Mastodon 5.0.x を動かしているサーバーなら、ソースを入れ替えるだけで乗り換えられます。**作業の前に、データベースのバックアップを取ってください。**

`mastodon` ユーザーで、Mastodon のフォルダ(普通は `~/live`)に入って実行します。

```bash
git remote add boyeodon https://github.com/boyeojulgae/boyeodon.git
git fetch boyeodon --tags
git checkout v1.0.0

bundle install
yarn install --immutable
RAILS_ENV=production bin/rails db:migrate
RAILS_ENV=production bin/rails assets:precompile
```

終わったら、root でサービスを再起動します。

```bash
systemctl restart mastodon-web mastodon-sidekiq mastodon-streaming
```

`db:migrate` では、絵文字リアクションを保存する表(`favourite_reactions`)が追加されます。Mastodon に戻す場合も、この表が残るだけで、Mastodon の動作には影響しません。

## Boyeodon をアップデートする

```bash
git fetch boyeodon --tags
git checkout v1.0.2   # 新しいバージョンのタグ

bundle install
yarn install --immutable
RAILS_ENV=production bin/rails db:migrate
RAILS_ENV=production bin/rails assets:precompile
```

そのあと、サービスを再起動します。必ず [CHANGELOG](CHANGELOG.md) を読んで、バージョンごとの注意点を確かめてください。

## Boyeodon の設定

### ソースコードのリンク

AGPL では、利用者に、動いているソースコードへのリンクを示す必要があります。`.env.production` に次を書くと、画面の下の「ソースコード」が、このリポジトリの該当バージョンを指します。

```bash
GITHUB_REPOSITORY=boyeojulgae/boyeodon
SOURCE_TAG=v1.0.0
```

自分で改造した場合は、`GITHUB_REPOSITORY` を自分のフォークに変えてください。

`MASTODON_VERSION_METADATA` は書かないでください(書くと、その値が `boyeodon.1.0.0` の後ろに付きます)。以前の Boyeodon で `MASTODON_VERSION_METADATA=boyeodon` と書いていた場合は、そのままでも問題ありませんが、消してかまいません。

### 画像の WebP 保存

`.env.production` に書きます。書かなければ `off` です。

```bash
# remote: 他のサーバーから取り込んだ画像だけを WebP にする
# all:    自分のサーバーの利用者がアップロードした画像も WebP にする
# off:    変換しない
BOYEODON_WEBP=remote
```

変換されるのは、設定のあとに新しく保存される JPEG と PNG の静止画だけです。GIF のアニメーションと、自分のサーバーの利用者のアイコンとヘッダーは変換しません(他のサーバーに、画像の形式を伝えているためです)。

### サーバーの状態パネルの設定

Mastodon の systemd の設定(`ProcSubset=pid`)のままだと、CPU とメモリの数字を読めず、0% のままになります。次の設定を追加してください。

```bash
mkdir -p /etc/systemd/system/mastodon-web.service.d
cp dist/boyeodon/mastodon-web-server-stats.conf /etc/systemd/system/mastodon-web.service.d/
systemctl daemon-reload && systemctl restart mastodon-web
```

他のプロセスの情報は、今までどおり見えないままです(`ProtectProc=invisible`)。

## 困ったとき

- まず、[Mastodon の公式ドキュメント](https://docs.joinmastodon.org/admin/troubleshooting/) で、同じことが Mastodon でも起きるかを確かめてください。
- Boyeodon で追加した機能の不具合は、[Issues](https://github.com/boyeojulgae/boyeodon/issues) に報告してください。
- 脆弱性は、Issue に書かずに [SECURITY.md](../../SECURITY.md) の方法で知らせてください。
