# SimpleCountingAPP

SimpleCountingAPP 是一个包含 iOS 客户端和 Python 后端的计数应用项目。

## 项目结构

```text
SimpleCountingAPP/
├── SimpleCountingAPP/          # SwiftUI iOS 客户端
├── SimpleCountingAPP.xcodeproj # Xcode 工程
├── backend/                    # Flask 后端
├── docs/                       # 项目文档
└── scripts/                    # 本地初始化脚本
```

## 快速初始化

### 1. 初始化后端环境

```bash
./scripts/init_backend.sh
```

这个脚本会完成这些事情：

- 创建 `backend/.venv`
- 安装 `backend/requirements.txt` 中的依赖
- 如果不存在 `backend/.env`，自动基于 `backend/.env.example` 生成

### 2. 配置后端环境变量

默认会生成 `backend/.env`，本地开发至少需要确认以下配置：

```env
MONGODB_URI=mongodb://localhost:27017/
MONGODB_DB=simplecounting
FLASK_ENV=development
FLASK_PORT=5678
```

如果暂时不接 Stripe，可以先保留示例值，等支付功能联调时再替换。

### 3. 启动后端

```bash
cd backend
.venv/bin/python app.py
```

服务默认运行在 [http://localhost:5678](http://localhost:5678)。

### 4. 启动 iOS 客户端

```bash
open SimpleCountingAPP.xcodeproj
```

然后在 Xcode 中选择模拟器或真机运行。

## 文档

- [项目总览](docs/README.md)
- [架构说明](docs/ARCHITECTURE.md)
- [功能清单](docs/FEATURES.md)
- [皮肤系统](docs/SKIN_SYSTEM.md)
- [后端说明](backend/docs/README.md)
- [后端 API](backend/docs/API.md)
