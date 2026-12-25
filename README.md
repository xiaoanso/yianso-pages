# Cloudflare Pages + KV

标准 Cloudflare Pages 项目（Advanced mode），Worker 入口为 `public/_worker.js`，支持 KV 存储配置。

## 目录结构

```
public/
  _worker.js   # Pages Functions 入口（处理所有动态请求）
  index.html   # 静态首页
wrangler.toml  # Pages 配置 + KV 绑定
```

## 部署

### 方式一：Dashboard（Git 集成或直接上传）
1. 创建 KV 命名空间：Workers & Pages → KV → Create namespace
2. Pages 项目 → Settings → Functions → KV namespace bindings，添加绑定：变量名 `KV`，选择命名空间（Production 与 Preview 各绑定一次）
3. 构建输出目录填 `public`，无需构建命令

### 方式二：Wrangler CLI
```bash
npm install
npm run kv:create           # 创建生产 KV，把返回的 id 填入 wrangler.toml
npm run kv:create-preview   # 创建预览 KV，把 id 填入 preview_id
npm run dev                 # 本地开发
npm run deploy              # 部署
```

## 配置优先级

环境变量 > KV（key 为 `config` 的 JSON）> 代码默认值。
支持的配置项：`uuid`、`proxyip`、`proxyips`、`cdnip`、`ip1`~`ip13`、`pt1`~`pt13`。

- `uuid`：用户 UUID，同时作为订阅/管理路径
- `proxyips`：代理 IP 池，KV 中可为数组或逗号分隔字符串；环境变量 `proxyips` 用逗号分隔。每次请求随机选取一个，可带端口（如 `1.2.3.4:8443`）
- `proxyip`：单个代理 IP，设置后优先于 `proxyips`

## KV 配置管理接口

以 UUID 作为路径鉴权（`{uuid}` 为当前生效的 UUID）：

```bash
# 查看 KV 配置
curl https://<你的域名>/{uuid}/config

# 保存配置
curl -X POST https://<你的域名>/{uuid}/config \
  -H 'Content-Type: application/json' \
  -d '{"uuid":"你的UUID","proxyips":["pyip1.example.com:443","pyip2.example.com"],"cdnip":"www.visa.com.sg"}'

# 清空 KV 配置
curl -X DELETE https://<你的域名>/{uuid}/config
```