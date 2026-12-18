# discourse-flag-block

Discourse 个人拉黑插件。登录用户可以拉黑帖子、话题和其他用户；规则只影响操作者自己的阅读视图，
不删除论坛内容、不通知对方、不自动举报，也不会产生审核或处罚记录。

## 功能

| 操作 | 生效范围 |
|--|--|
| 拉黑普通回复 | 只隐藏这篇帖子 |
| 拉黑话题，或拉黑话题首帖 | 自动归一为话题规则，隐藏整个话题 |
| 拉黑用户 | 隐藏该用户的全部话题与帖子 |
| 后台开启联动 | 拉黑帖子 / 话题时同时保存一条作者拉黑规则；两条规则独立，取消其中一条不会取消另一条 |

- 首帖通过帖子接口提交时也会由服务端归一为话题规则，不会出现重复的帖子 / 话题记录。
- 仅当前论坛、当前登录账号生效；普通用户可使用，管理员 / 版主保留完整审核视图，不开放此接口。
- 只处理公开帖子、话题与标准阅读接口；私信、聊天、邮件摘要不在插件范围内。
- 后台开关 `flag_block_block_user_when_blocking_content` 默认关闭，只影响之后的拉黑操作。
- 没有批量取消接口；客户端可逐条 `DELETE`。
- `flag_block_enabled` 是插件总开关，默认开启。

## 后台配置

`管理 → 插件 → discourse-flag-block → 设置`：

| 设置 | 默认 | 说明 |
|--|--|--|
| `flag_block_enabled` | 开启 | 插件总开关 |
| `flag_block_block_user_when_blocking_content` | 关闭 | 拉黑帖子或话题时同时拉黑作者 |

## 网页端

- 帖子 / 话题「更多」菜单里有「拉黑…」：普通回复可选拉黑帖子、拉黑话题或拉黑用户；首帖直接按话题处理。
- 用户卡片与个人资料提供「拉黑用户 / 取消拉黑用户」。
- 个人中心活动导航新增「拉黑管理」，分用户、话题、帖子三页签，支持分页、查看与取消。
- 个人中心地址：`/u/{当前用户名}/activity/blocked`，只对本人显示，后端也只返回当前账号规则。
- 有能力探测：列表成功返回才算插件可用；插件未安装 / 未启用、账号未登录或被拒绝时，APP 隐藏所有拉黑入口
  和设置里的「内容过滤」入口。

## API

基础路径：`/flag-block/api/v1`。所有接口要求当前登录用户，且账号不是管理员 / 版主。APP 应发送标准
Discourse 用户 API Key 请求头 `User-Api-Key` 与 `User-Api-Client-Id`；不要使用管理员 `Api-Key`。

### 接口

| 方法 | 路径 | 参数 | 成功响应 |
|--|--|--|--|
| GET | `/blocked_users.json` | `page`（默认 1）、`per_page`（默认 20、最大 100） | 200 `{ blocked_users: [...], meta: { page, per_page, total, total_pages, has_more } }` |
| GET | `/blocked_topics.json` | 同上 | 200 `{ blocked_topics: [...], meta }` |
| GET | `/blocked_posts.json` | 同上 | 200 `{ blocked_posts: [...], meta }` |
| POST | `/blocked_users.json` | 表单 `target_id={用户 ID}` | 200 `{ block: { type: "user", target_id, user_blocked: true } }` |
| POST | `/blocked_topics.json` | 表单 `target_id={话题 ID}` | 200 `{ block: { type: "topic", target_id, user_blocked: bool } }` |
| POST | `/blocked_posts.json` | 表单 `target_id={帖子 ID}` | 200；普通回复 `type: "post"`，首帖归一为 `type: "topic"` |
| DELETE | `/blocked_users/{用户 ID}.json` | — | 200 `{ "success": "OK" }` |
| DELETE | `/blocked_topics/{话题 ID}.json` | — | 200 `{ "success": "OK" }` |
| DELETE | `/blocked_posts/{帖子 ID}.json` | — | 200 `{ "success": "OK" }` |

- 列表按拉黑时间从新到旧；超过一页的列表需要按 `has_more` 继续读。
- POST / DELETE 幂等。对象不存在也返回成功，不会影响其他账号。
- 目标通常必须对当前用户可见；但本人在这层楼上有过动作（最常见的是举报后帖子被论坛自动隐藏）
  时，仍允许拉黑该帖子或话题，避免“举报成功、拉黑 404”。与本人无关的隐藏内容仍返回 404。
- 拉黑记录引用的帖子还在、但所属话题已经不存在的旧数据不会让 `blocked_posts` 整页 500；
  `topic_title` 返回空串，客户端按话题 ID 展示，用户仍可在拉黑管理里取消。
- 创建与删除都用 200，而不是 201 / 204，便于现有 APP 的统一 HTTP 客户端把 2xx 视为成功。
- 错误：401 未登录；403 为管理员 / 版主或当前账号被拒绝；404 为插件未启用 / 路由不存在；
  400 / 404 / 422 为参数错误或对象不存在；429 限流。

### 返回字段

- 用户：`user_id`、`username`、`name`、`avatar_template`、`profile_url`、`blocked_at`。
- 话题：`topic_id`、`title`、`slug`、`url`、`author_id`、`author_username`、`category_id`、`blocked_at`。
- 帖子：`post_id`、`topic_id`、`topic_title`、`post_number`、`excerpt`、`url`、`author_id`、
  `author_username`、`blocked_at`。

时间为 UTC ISO 8601。列表不保存正文副本，只返回当前对象信息。

### 用户 API Key scope

插件向 Discourse 的用户 API Key 机制注册了两个 scope：

- `discourse-flag-block:read_blocks`：三个 GET 列表接口；
- `discourse-flag-block:manage_blocks`：POST 与 DELETE。

需要单独申请权限的第三方客户端可以在标准 Discourse 用户 API Key 授权流程中申请这两个 scope。
`discourse-app-7` 现有授权使用标准的 `read,write,session_info,notifications`，其中 `write`
已允许这些请求方法，所以不必重新升级旧密钥。授权后每次请求带 `User-Api-Key` 和
`User-Api-Client-Id`。`Api-Key` + `Api-Username` 只用于管理员服务端测试，不应用于普通用户的 APP。

### 示例

```bash
BASE=https://forum.example/flag-block/api/v1
curl -sS -H "User-Api-Key: $KEY" -H "User-Api-Client-Id: $CLIENT_ID" \
  "$BASE/blocked_topics.json?page=1&per_page=100"

curl -sS -X POST -H "User-Api-Key: $KEY" -H "User-Api-Client-Id: $CLIENT_ID" \
  -H 'Content-Type: application/x-www-form-urlencoded' \
  --data 'target_id=123' "$BASE/blocked_posts.json"

curl -sS -X DELETE -H "User-Api-Key: $KEY" -H "User-Api-Client-Id: $CLIENT_ID" \
  "$BASE/blocked_posts/456.json"
```

## 过滤范围

- 话题列表、分类 / 标签 / 最新 / 热门等标准 `TopicQuery` 读取；
- 话题正文（`TopicView`）与直达话题 / 帖子的权限判断；
- 搜索（`Search` 的帖子查询，含聚合搜索）；
- 用户活动（`UserAction`）；
- 嵌套回复的可见性（当前版本存在 `NestedReplies::TreeLoader` 时挂接）；
- 站内通知的可见性（通过 Guardian 的可见范围）。

过滤在服务端查询 / 权限层完成，不靠 CSS 或前端隐藏。不同账号和匿名访问互不影响。管理员 / 版主不受
个人拉黑规则影响，审核队列与管理工作台保持完整内容。

## 数据表

- `discourse_flag_block_blocked_users(user_id, blocked_user_id)`，唯一索引 + 不自拉黑检查；
- `discourse_flag_block_blocked_topics(user_id, topic_id)`，唯一索引；
- `discourse_flag_block_blocked_posts(user_id, post_id)`，唯一索引；首帖不允许直接保存为帖子。

所有目标外键级联删除，删除账号会移除 TA 作为操作者或目标的规则。规则与内容分开保存，不复制正文。
用户被拉黑后新发布的内容自动不可见，不需要补记录。

## 本地开发与测试

当前项目的 `docker-compose.yml` 已通过本地卷挂载插件。重建 web 容器时会编译插件前端资源并执行
数据库迁移。也可以单独执行：

```bash
docker exec discourse-web bash -lc \
  'cd /var/www/discourse && RAILS_ENV=production bundle exec rake db:migrate'
```

交付前已在本地 Discourse 生命周期内回归：拉黑回复 / 话题 / 用户、首帖归一、服务端列表与正文过滤、
搜索与用户活动、跨账号隔离、联动与分别取消、管理员 403、插件禁用后的 404；APP 侧另做了 API 契约
检查、ArkTS HAP 编译和在模拟器上确认未安装插件的论坛不显示拉黑入口。
