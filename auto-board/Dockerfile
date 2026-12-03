# 直接复用已发布的多架构镜像，仅替换启动入口以注入 Supervisor 连接信息
# 国内直连 ghcr.io 会优先走 IPv6，常被 reset（read: connection reset by peer），
# 改用 GHCR 国内代理；若代理失效可换 ghcr.nju.edu.cn 或还原为 ghcr.io
FROM ghcr.chenby.cn/michaelggr/auto-board:latest
COPY run.sh /run.sh
RUN chmod +x /run.sh
CMD ["/run.sh"]
