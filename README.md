# warp-wireproxy (Docker)

zen-node `warp-wireproxy` 单文件部署的 Docker 镜像。GitHub Actions 自动构建并推送到 GHCR。

- 镜像：`ghcr.io/2061969365/warp-wireproxy-docker:latest`
- 架构：`linux/amd64`
- 基线：`node:22-bookworm-slim`，内置 `zen-direct` / `wireproxy` / `wgcf`（启动时复制到数据目录，校验通过后不再联网下载）

## 快速开始

```bash
docker run -d --name warp-wireproxy \
  -p 8080:8080 \
  -e NODE_TOKEN='换成你自己的长随机口令' \
  -v warp-data:/data \
  ghcr.io/2061969365/warp-wireproxy-docker:latest
```

首次启动会在 `/data/.zen` 下生成配置、WARP 账户与日志。

### docker compose

```bash
cat > .env <<'EOF'
NODE_TOKEN=换成你自己的长随机口令
EOF
docker compose up -d
```

## 端口

| 端口 | 用途 |
| --- | --- |
| `8080` / `$PORT` | 对外网关：`/healthz`、`/health`、`/v1/*`（OpenAI 兼容）、管理接口 |
| `18081` / `$ZEN_PORT` | 内部 gateway，仅监听 `127.0.0.1`，不需要映射 |
| `18080` / `$EGRESS_PORT` | 内部 WARP 代理，仅监听 `127.0.0.1`，不需要映射 |

## 主要环境变量

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `PORT` | `8080` | 对外监听端口，必须设置 |
| `NODE_TOKEN` | 内置默认口令 | 管理接口 Bearer 口令，生产环境务必覆盖 |
| `LOG_DIR` | `/data/.zen` | 运行数据、日志、二进制缓存目录 |
| `PUBLIC_URL` | 自动学习 | 对外访问地址 |
| `ASSETS_BASE_URL` | zen-node-assets `v2026.12.02` | 二进制/校验和来源 |
| `EGRESS_MODE` | `auto` | `auto` 走 WARP，`direct` 直连 |
| `ALLOW_DIRECT_FALLBACK` | `0` | WARP 不可用时是否回退直连 |
| `ROTATE_INTERVAL_SEC` | `0` | 定期轮换出口 IP（秒，0 关闭） |
| `ROTATE_429_THRESHOLD` | `1` | 连续 429 达到阈值后轮换（0 关闭） |

其余参数见 `index.js` 顶部配置区。

## 接口

- `GET /healthz`：存活探针（Docker HEALTHCHECK 使用）
- `GET /health`：网关健康、出口 IP、统计
- `/v1/*`：OpenAI 兼容数据面（SSE 透传）
- `GET /_zen/node/v1/status|manifest|logs`：管理接口，需 `Authorization: Bearer $NODE_TOKEN`
- `POST /_zen/node/v1/start|stop|restart|rotate|reload|apply|update|rollback`

```bash
curl -s http://127.0.0.1:8080/healthz
curl -s -H "Authorization: Bearer $NODE_TOKEN" http://127.0.0.1:8080/_zen/node/v1/status
```

## 构建

```bash
docker build -t warp-wireproxy .
```

推送 `main` 或 `v*` tag 时，工作流 `.github/workflows/docker.yml` 会自动构建并推送：

- `ghcr.io/2061969365/warp-wireproxy-docker:latest`
- `ghcr.io/2061969365/warp-wireproxy-docker:2026.12.02`
- `ghcr.io/2061969365/warp-wireproxy-docker:sha-xxxxxxx`

> 二进制为 `linux/amd64`，因此镜像只发布 `amd64`。需要其他架构时替换 `ASSETS_BASE_URL` 并调整 `platforms`。

## 注意

- 容器以非 root 用户 `node` 运行；使用宿主机目录挂载时先执行 `chown -R 1000:1000 ./data`。
- 默认管理口令公开在源码中，请务必通过 `NODE_TOKEN` 覆盖。
