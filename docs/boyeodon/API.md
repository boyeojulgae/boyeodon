# アプリ向けの API

Boyeodon が Mastodon の API に足しているものの一覧です。アプリから Boyeodon の機能を使うときに読んでください。

ここにないものは、すべて [Mastodon の API](https://docs.joinmastodon.org/methods/) と同じです。Boyeodon が足しているのは項目とエンドポイントだけで、Mastodon にある項目の意味は変えていません。そのため、Boyeodon に対応していないアプリでもふつうに使えます。

## Boyeodon のサーバーかどうかを見分ける

`GET /api/v2/instance` の `version` に `+boyeodon.` が入っていれば Boyeodon です。

```
5.0.0+boyeodon.1.0.1
```

`+` の前が、もとにした Mastodon のバージョン、`boyeodon.` のあとが Boyeodon のバージョンです。次の API は Boyeodon 1.0.1 から使えます。

## 絵文字リアクション

リアクションは「絵文字の付いたお気に入り」です。お気に入りの数(`favourites_count`)にも数えます。

### 投稿に付いているリアクション

投稿の JSON(Status)に、次の2つの項目が入ります。

| 項目          | 内容                                                                                                               |
| ------------- | ------------------------------------------------------------------------------------------------------------------ |
| `reactions`   | 絵文字ごとの数。自分のサーバーの投稿で、お気に入りが1つ以上あるときだけ入ります。                                  |
| `my_reaction` | ログイン中のアカウントが付けたリアクション。お気に入りが絵文字なしのとき、お気に入りしていないときは `null` です。 |

```json
{
  "favourited": true,
  "favourites_count": 6,
  "my_reaction": { "name": "🎉" },
  "reactions": [
    { "name": "🎉", "count": 5 },
    {
      "name": "blobcat",
      "count": 1,
      "url": "https://…/blobcat.png",
      "static_url": "https://…/blobcat.png"
    }
  ]
}
```

`name` は Unicode の絵文字か、カスタム絵文字のショートコード(`:` なし)です。カスタム絵文字のときだけ `url` と `static_url` が入ります。

### 通知に付いているリアクション

お気に入りの通知(グループ化した通知 `/api/v2/notifications`)の各グループに、`reactions` が入ります。

```json
{ "type": "favourite", "reactions": [{ "account_id": "123", "name": "👍" }] }
```

### リアクションを送る

```
POST /api/v1/statuses/:id/react
```

| パラメーター | 内容                                                                                                   |
| ------------ | ------------------------------------------------------------------------------------------------------ |
| `name`(必須) | Unicode の絵文字(`👍`)、または自分のサーバーのカスタム絵文字のショートコード(`blobcat` か `:blobcat:`) |

- 必要なスコープ: `write:favourites`
- 返り値: 投稿の JSON(Status)
- 絵文字として使えないものを送ると `422` を返します。
- リアクションは1つの投稿に1人1つです。別の絵文字を送ると置き換わります。同じ絵文字をもう一度送っても何もしません。
- 他のサーバーの投稿には、Misskey と同じ形の `Like` として配送します。Misskey などでは絵文字のリアクションとして、Mastodon などではお気に入りとして届きます。

### リアクションを取り消す

今までのお気に入りの取り消しと同じです。

```
POST /api/v1/statuses/:id/unfavourite
```

## サーバーの状態

```
GET /api/v1/admin/boyeodon/server_stats
```

- 管理者のアカウントだけが使えます(必要なスコープ: `admin:read`)。それ以外は `403` を返します。
- 呼ぶたびに、その時点の値を返します。CPU はくり返し呼ぶと、前回からの使用率になります。ディスク、データベース、Redis、ジョブの数は 30 秒ごとに更新します。
- 読めなかった値は `null` になります。

```json
{
  "sampled_at": "2026-12-29T12:22:17Z",
  "uptime_seconds": 93784,
  "load_average": [0.01, 0.06, 0.08],
  "cpu": { "cores": 2, "usage_percent": 24.0 },
  "memory": {
    "total_bytes": 4080218112,
    "used_bytes": 2469396480,
    "used_percent": 59.0
  },
  "swap": { "total_bytes": 0, "used_bytes": 0, "used_percent": 0.0 },
  "disk": {
    "total_bytes": 105226698752,
    "used_bytes": 65498251264,
    "used_percent": 62.0,
    "mount_point": "/"
  },
  "database_bytes": 38654705664,
  "redis_bytes": 22020096,
  "sidekiq": {
    "processes": 1,
    "busy": 0,
    "enqueued": 0,
    "retries": 2,
    "dead": 0,
    "default_latency_seconds": 0.0,
    "processed": 1843920,
    "processed_per_minute": 35
  }
}
```

| 項目                              | 内容                                                                     |
| --------------------------------- | ------------------------------------------------------------------------ |
| `sidekiq.enqueued`                | 待機中のジョブの数                                                       |
| `sidekiq.retries`                 | 再試行を待っているジョブの数                                             |
| `sidekiq.dead`                    | 失敗して諦めたジョブの数                                                 |
| `sidekiq.default_latency_seconds` | `default` キューで、いちばん古いジョブが待っている秒数                   |
| `sidekiq.processed_per_minute`    | 前回の更新から、1分あたりに処理したジョブの数。最初の1回は `null` です。 |
