#!/bin/sh
set -e

# 从 add-on 配置读取可选项（/data/options.json 由 Supervisor 生成）
read_option() {
  node -e "try{const v=require('/data/options.json')['$1'];process.stdout.write(v===undefined||v===null?'':String(v))}catch(e){process.stdout.write('')}"
}

# 只有非空才导出，避免空字符串覆盖代码里的默认值
export_if_set() {
  local v
  v="$(read_option "$1")"
  if [ -n "$v" ]; then export "$2=$v"; fi
}

GATEWAY_URL="$(read_option gateway_url)"
if [ -n "${GATEWAY_URL}" ]; then
  export GATEWAY_URL
fi

# 极客版云端自动登录：把粘贴的授权 JSON 落到 /data，应用会每 60s 自动取码并重连
node -e "const fs=require('fs');try{const o=require('/data/options.json');const s=String(o.mijia_auth_json||'').trim();if(s){fs.writeFileSync('/data/mijia-auth.json',s);console.log('[run] 已写入 mijia-auth.json')}}catch(e){console.log('[run] 写入授权文件失败: '+e.message)}"
export MIJIA_AUTH_FILE="/data/mijia-auth.json"
export_if_set mijia_gateway_did MIJIA_GATEWAY_DID

# 看板令牌：填了就固定，留空则由应用每次启动随机生成并打印到日志
BOARD_TOKEN="$(read_option board_token)"
if [ -n "${BOARD_TOKEN}" ]; then
  export BOARD_TOKEN
fi

# HA 连接：优先用显式配置的 ha_url + ha_token（长期令牌直连，规避 supervisor 代理个别端点 401）；
# 未配置则回退 Supervisor 注入（http://supervisor/core + SUPERVISOR_TOKEN）
HA_URL_OPT="$(read_option ha_url)"
HA_TOKEN_OPT="$(read_option ha_token)"
if [ -n "${HA_URL_OPT}" ] && [ -n "${HA_TOKEN_OPT}" ]; then
  export HA_URL="${HA_URL_OPT}"
  export HA_TOKEN="${HA_TOKEN_OPT}"
else
  export HA_URL="http://supervisor/core"
  export HA_TOKEN="${SUPERVISOR_TOKEN}"
fi

# ===== 电视看板 /tv =====
export_if_set tv_token TV_TOKEN
export_if_set tv_refresh_sec TV_REFRESH_SEC
export_if_set ticktick_token TICKTICK_TOKEN

# ===== 音乐与播放 =====
export_if_set lastfm_api_key LASTFM_API_KEY
export_if_set lastfm_user LASTFM_USER
export_if_set lastfm_base_url LASTFM_BASE_URL
export_if_set bilibili_cookie BILIBILI_COOKIE
export_if_set navidrome_url NAVIDROME_URL
export_if_set navidrome_user NAVIDROME_USER
export_if_set navidrome_password NAVIDROME_PASSWORD
export_if_set navidrome_format NAVIDROME_FORMAT
export_if_set speaker_entity TV_SPEAKER_ENTITY
export_if_set speaker_service TV_SPEAKER_SERVICE
export_if_set public_base_url PUBLIC_BASE_URL
export_if_set itunes_country ITUNES_COUNTRY
export_if_set itunes_base_url ITUNES_BASE_URL

# bool 需要显式转成 1/0：应用里用 !== '0' 判断，不接受 "false"
BILI_ENABLED="$(node -e "try{const o=require('/data/options.json');process.stdout.write(o.bilibili_enabled===false?'0':'1')}catch(e){process.stdout.write('1')}")"
export BILIBILI_ENABLED="$BILI_ENABLED"

# 数据落在 add-on 持久目录，纳入 HA 快照（含每日备份 /data/backup）
export DB_PATH="/data/auto-board.db"
export TZ="Asia/Shanghai"

# 容器内监听全部网卡；对外仅由 add-on 端口映射暴露 3423
exec npx next start -H 0.0.0.0 -p 3423
