#!/bin/sh
set -e

# 从 add-on 配置读取可选项（/data/options.json 由 Supervisor 生成）
read_option() {
  node -e "try{const v=require('/data/options.json')['$1'];process.stdout.write(v===undefined||v===null?'':String(v))}catch(e){process.stdout.write('')}"
}

# 主看板令牌：填了就固定，留空则由应用每次启动随机生成并打印到日志
BOARD_TOKEN="$(read_option board_token)"
if [ -n "${BOARD_TOKEN}" ]; then
  export BOARD_TOKEN
fi

# HA 连接走 Supervisor 注入（应用内只读，不需要用户配置）
export HA_URL="http://supervisor/core"
export HA_TOKEN="${SUPERVISOR_TOKEN}"

# 其余配置（米家授权、滴答、Last.fm、音乐库、播放、电视令牌）统一在应用内 /settings 页面完成，
# 保存在 /data/auto-board.db 的 kv 表里，随 HA 快照一起备份。
export DB_PATH="/data/auto-board.db"
export TZ="Asia/Shanghai"

# 容器内监听全部网卡；对外仅由 add-on 端口映射暴露 3423
exec npx next start -H 0.0.0.0 -p 3423
