# SimpleCountingAPP Backend

Python后端服务，为SimpleCountingAPP提供用户认证、数据同步和支付服务。

## 功能特性

- ✅ 用户认证系统（注册、登录、JWT令牌）
- ✅ 用户信息管理（用户名、邮箱、头像等）
- ✅ 计数数据云存储（支持跨平台同步）
- ✅ Stripe支付集成
- ✅ MongoDB数据存储
- ✅ RESTful API设计

## 技术栈

- **框架**: Flask (Python 3.8+)
- **数据库**: MongoDB
- **认证**: JWT (JSON Web Tokens)
- **支付**: Stripe API
- **密码加密**: bcrypt
- **API文档**: 自动生成的OpenAPI规范

## 项目结构

```
backend/
├── app.py                  # Flask应用入口
├── config.py               # 配置文件
├── requirements.txt        # Python依赖
├── models/
│   ├── user.py            # 用户模型
│   └── count_item.py      # 计数项模型
├── routes/
│   ├── auth.py            # 认证路由
│   ├── users.py           # 用户信息路由
│   ├── count_items.py     # 计数数据路由
│   └── payments.py        # 支付路由
├── services/
│   ├── auth_service.py    # 认证服务
│   ├── payment_service.py # 支付服务
│   └── storage_service.py # 数据存储服务
└── utils/
    ├── jwt_utils.py       # JWT工具
    └── validators.py      # 数据验证工具
```

## 快速开始

### 1. 创建 Conda 环境

```bash
cd backend
conda env create -f environment.yml
conda activate simplecounting-backend
```

### 2. 配置环境变量

创建 `.env` 文件：

```env
# MongoDB配置
MONGODB_URI=mongodb://localhost:27017/
MONGODB_DB=simplecounting

# JWT密钥
JWT_SECRET_KEY=your-secret-key-here

# Stripe配置
STRIPE_SECRET_KEY=sk_test_your_stripe_key
STRIPE_PUBLISHABLE_KEY=pk_test_your_stripe_key
STRIPE_WEBHOOK_SECRET=whsec_your_webhook_secret

# 服务器配置
FLASK_ENV=development
FLASK_PORT=5678
```

### 3. 启动服务

```bash
./start.sh
```

服务将在 `http://localhost:5678` 启动。

如果 `5678` 已被占用，开发环境会自动切换到下一个可用端口。

## API文档

详细的API文档请参考 [API.md](API.md)

## 数据模型

### User（用户）
```python
{
  "_id": ObjectId,
  "username": str,
  "email": str,
  "password_hash": str,
  "avatar_url": str (optional),
  "created_at": datetime,
  "updated_at": datetime
}
```

### CountItem（计数项）
```python
{
  "_id": ObjectId,
  "user_id": ObjectId,
  "name": str,
  "count": int,
  "created_at": datetime,
  "updated_at": datetime
}
```

### Purchase（购买记录）
```python
{
  "_id": ObjectId,
  "user_id": ObjectId,
  "item_id": str,
  "amount": int,
  "currency": str,
  "payment_intent_id": str,
  "status": str,
  "created_at": datetime
}
```

## 安全性

- 密码使用 bcrypt 加密存储
- 使用 JWT 进行身份认证
- API请求需要有效的认证令牌
- 支付敏感信息通过HTTPS传输
- Stripe Webhook 签名验证

## 部署

### 使用 Docker

```bash
./deploy-docker.sh
```

默认会：

- 构建镜像 `simplecounting-backend`
- 启动容器 `simplecounting-backend`
- 读取当前目录 `.env`
- 映射端口 `5678:5678`
- 使用 `--restart unless-stopped`

常见自定义方式：

```bash
HOST_PORT=8080 ./deploy-docker.sh
CONTAINER_NAME=simplecounting-api-prod ./deploy-docker.sh
ENV_FILE=/path/to/production.env ./deploy-docker.sh
```

### 使用 Gunicorn

```bash
gunicorn -w 4 -b 0.0.0.0:5678 app:app
```

## 环境管理

- 本项目统一使用 Conda 环境 `simplecounting-backend`
- 依赖定义文件为 `environment.yml`
- 启动脚本为 `./start.sh`
- Docker 部署脚本为 `./deploy-docker.sh`
- `requirements.txt` 保留给 Docker 和纯 pip 场景使用

## 开发

### 运行测试
```bash
pytest tests/
```

### 代码格式化
```bash
black .
flake8 .
```

## 许可证

MIT License
