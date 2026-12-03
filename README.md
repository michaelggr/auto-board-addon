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
4. 启动应用，点「打开 Web UI」进入主看板
5. 点顶部「设置」，在页面内完成米家扫码授权、滴答授权等配置（保存后立即生效）

## 配置方式

除 `board_token` 外，所有配置都在应用内「设置」页完成（`http://<HA机器IP>:3423/settings`），保存在 `/data/auto-board.db`，随 HA 快照一起备份。

| 设置卡片 | 操作 |
| --- | --- |
| 米家账号 | 点「扫码授权」，用米家 App 扫码，自动生成授权文件并让极客版会话重连 |
| 滴答清单 | 在滴答开放平台创建应用，填 Client ID / Secret 后点授权，回调自动保存令牌 |
| 音乐 | 每日推荐歌默认取 B 站音乐排行榜，无需配置；配置 Navidrome 后作为兜底随机播放 |
| 极空间音乐库 | 填 Navidrome 地址 / 账号，可先测试再保存 |
| 播放 | 填音箱实体、HA 播放服务、应用对外地址 |
| 大模型分析 | 填 OpenAI 兼容接口（如 DeepSeek），打开电视看板自动分析当天内容 |
| 访问令牌 | 可修改主看板令牌和电视看板令牌 |

滴答授权需要把设置页显示的回调地址登记到滴答开放平台；通过 HA 面板内嵌打开 `/tv` 时，先填好「播放」卡片里的应用对外地址。

HA 配置页只保留一个可选项：

| 配置项 | 说明 |
| --- | --- |
| `board_token` | 主看板令牌兜底；不填则每次启动随机生成，需从日志复制 |

网关地址、登录码、HA 地址与令牌、刷新间隔、官方接口地址、B 站音源、转码格式等均由应用自动处理。

## 电视端使用

- 电视浏览器打开 `http://<HA所在机器IP>:3423/tv`，建议设为电视浏览器主页
- 配置 `tv_token` 时（在设置页填写），首次访问用 `http://<IP>:3423/tv?token=xxx`，之后浏览器会记住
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
    sidebar_title: 智能看板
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
