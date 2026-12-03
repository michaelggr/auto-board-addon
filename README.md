# auto-board Home Assistant Add-on

将 [auto-board](https://github.com/michaelggr/auto-board)（米家极客版 + Home Assistant 双源自动化看板）以 Add-on 形式装进 Home Assistant。

## 能力

- **自动化看板**：极客版规则、触发统计、日志审计
- **电视端「今日看板」`/tv`**：滴答清单任务、设备环境与告警、AI/规则建议、每日推荐歌曲
- **音乐播放**：B 站优先，Navidrome 本地库与 iTunes 试听兜底，一键推到 HA 音箱
- HA 地址与令牌由 Supervisor 自动注入，**无需手填 `HA_URL` / `HA_TOKEN`**
- 数据（SQLite + 每日备份）保存在 add-on 的 `/data`，**随 HA 快照一起备份**
- 随 HA 开机自启、由 HA 统一管理与重启
- 支持 amd64 与 aarch64（树莓派）

## 安装

> 注意：HA 2026.2 起「加载项」改名「应用（Apps）」，2026.11 引入 Marketplace（原 HACS）。
> **本仓库是应用（App），必须在「设置 → 应用 → 应用商店」里添加，不能在 Marketplace 添加**。

1. HA → **设置 → 应用 → 应用商店** → 右上角「⋮」→ **仓库**
2. 填入：`https://github.com/michaelggr/auto-board-addon` → 添加
3. 回到商店列表，找到 **auto-board** → 安装
4. 打开「配置」页填写需要的项（见下表），保存后启动
5. 点「打开 Web UI」访问主看板；电视访问 `http://<HA所在机器IP>:3423/tv`

## 配置项

### 基础

| 配置项 | 说明 |
| --- | --- |
| `gateway_url` | 极客版网关地址；**留空则从米家云端自动获取** |
| `mijia_auth_json` | 扫码授权得到的 `mijia-auth.json` 内容，粘贴一次即可免输登录码 |
| `mijia_gateway_did` | 中枢网关 DID，默认 `1184711570` |
| `board_token` | 主看板访问令牌；留空则每次启动随机生成并打印到日志，建议固定 |
| `ha_url` / `ha_token` | 长期令牌直连；留空自动使用 Supervisor 注入 |

配置 `mijia_auth_json` 后，应用每 60 秒自动取一次性登录码并重连，**不需要再手动输入登录码**；自动取码失败时仍可在看板黄条手动输码兜底。

### 电视看板 `/tv`

| 配置项 | 说明 |
| --- | --- |
| `tv_token` | TV 页面只读令牌；设置后电视首次访问需带 `?token=xxx` |
| `tv_refresh_sec` | 页面自动刷新秒数，默认 60 |
| `ticktick_token` | 滴答清单开放平台 access token（拉取今日任务） |

### 音乐与播放

| 配置项 | 说明 |
| --- | --- |
| `lastfm_api_key` / `lastfm_user` | Last.fm 听歌记录与每日推荐；两项都填才启用 |
| `lastfm_base_url` | Last.fm 反代地址，国内访问不稳定时使用 |
| `bilibili_enabled` | B 站音源，默认开启 |
| `bilibili_cookie` | 可选，浏览器复制的完整 cookie，提高搜索成功率 |
| `navidrome_url` / `navidrome_user` / `navidrome_password` | 极空间 Navidrome 本地音乐库 |
| `navidrome_format` | 推给音箱的转码格式，默认 `mp3`，由 Navidrome 把 flac 转码 |
| `speaker_entity` | 播放用的 HA 音箱实体，如 `media_player.xiaoai_speaker`；留空则不显示播放按钮 |
| `speaker_service` | HA 播放服务，默认 `media_player.play_media`；小爱可改 `xiaomi_miot.play_url` |
| `public_base_url` | 音箱访问 auto-board 的地址，如 `http://192.168.1.10:3423` |
| `itunes_country` / `itunes_base_url` | iTunes 试听地区与反代地址 |

## 电视端使用

- 电视浏览器打开 `http://<HA所在机器IP>:3423/tv`，建议设为电视浏览器主页
- 配置 `tv_token` 时，首次访问用 `http://<IP>:3423/tv?token=xxx`，之后浏览器会记住
- 电视开机自启：在米家或 HA 做「早上定时 / 人体传感器 → 电视开机」自动化
- 播放按钮会把歌曲推到 `speaker_entity`；通过 HA 面板内嵌打开 `/tv` 时，**务必配置 `public_base_url`**，否则音箱拿到的代理地址不可达

## 可选：加进 HA 侧边栏

HA 2026.11 已移除 `panel_iframe`，改用 `panel_custom` 加载一个自定义元素。

1. 新建 `/config/www/tv-panel.js`：

```js
class TvPanel extends HTMLElement {
  connectedCallback() {
    this.style.display = 'block';
    this.style.height = '100%';
    this.innerHTML =
      '<iframe src="http://192.168.1.10:3423/tv?token=你的TV_TOKEN" ' +
      'style="border:0;width:100%;height:100vh;display:block"></iframe>';
  }
}
customElements.define('tv-panel', TvPanel);
```

2. 在 `configuration.yaml` 加：

```yaml
panel_custom:
  - name: tv-dashboard
    sidebar_title: 今日看板
    sidebar_icon: mdi:television
    url_path: tv-dashboard
    module_url: /local/tv-panel.js
    require_admin: false
```

3. 重启 HA，侧边栏出现「今日看板」。未设置 `tv_token` 时去掉 URL 里的 `?token=`。

## 端口与网络

- add-on 映射 `3423` 到宿主机，局域网内可访问
- 未使用 host 网络，容器仍可正常访问局域网内的极客版网关、HA、Navidrome 与 B 站
- 请务必设置 `board_token` / `tv_token` 或使用强随机默认值，避免同网段随意读写

## 镜像更新

`auto-board` 仓库推送 `master` 后，GitHub Actions 会自动构建并发布 `ghcr.io/michaelggr/auto-board:latest`。
本 add-on 直接复用该镜像；代码更新后，等 Actions 完成，到应用页点「重建」即可生效。
