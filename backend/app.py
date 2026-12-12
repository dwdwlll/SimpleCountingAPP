"""
Flask应用主文件
"""
import os
import socket

from flask import Flask
from flask_cors import CORS
from pymongo import MongoClient
from config import config
from routes import (
    init_auth_routes,
    init_users_routes,
    init_count_items_routes,
    init_payments_routes
)


def create_app(config_name='default'):
    """
    创建Flask应用
    
    Args:
        config_name: 配置名称
    
    Returns:
        Flask应用实例
    """
    app = Flask(__name__)
    
    # 加载配置
    app.config.from_object(config[config_name])
    config[config_name].init_app(app)
    
    # 启用CORS
    CORS(app, resources={r"/api/*": {"origins": "*"}})
    
    # 连接MongoDB
    client = MongoClient(app.config['MONGODB_URI'])
    db = client[app.config['MONGODB_DB']]
    
    # 注册蓝图
    app.register_blueprint(init_auth_routes(db))
    app.register_blueprint(init_users_routes(db))
    app.register_blueprint(init_count_items_routes(db))
    app.register_blueprint(init_payments_routes(db))
    
    # 健康检查路由
    @app.route('/health')
    def health_check():
        return {'status': 'ok', 'message': 'SimpleCountingAPP Backend is running'}, 200
    
    # 根路由
    @app.route('/')
    def index():
        return {
            'name': 'SimpleCountingAPP Backend API',
            'version': '1.0.0',
            'endpoints': {
                'auth': '/api/auth',
                'users': '/api/users',
                'count_items': '/api/count-items',
                'payments': '/api/payments',
                'health': '/health'
            }
        }, 200
    
    return app


APP_ENV = os.getenv('FLASK_ENV', 'development')
app = create_app(APP_ENV)
RUNTIME_PORT_ENV = 'SIMPLECOUNTING_RUNTIME_PORT'


def _port_is_available(port):
    """检查端口是否可用。"""
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        return sock.connect_ex(('127.0.0.1', port)) != 0


def _resolve_dev_port(preferred_port):
    """开发环境下自动寻找可用端口，避免因常见端口冲突直接启动失败。"""
    if _port_is_available(preferred_port):
        return preferred_port

    for candidate in range(preferred_port + 1, preferred_port + 11):
        if _port_is_available(candidate):
            print(
                f"Port {preferred_port} is already in use, "
                f"switching to available port {candidate}"
            )
            return candidate

    return preferred_port


def _resolve_runtime_port(preferred_port):
    """在开发环境重载时复用首次解析出的端口，避免日志和实际端口不一致。"""
    existing_port = os.getenv(RUNTIME_PORT_ENV)
    if existing_port:
        return int(existing_port)

    resolved_port = preferred_port
    if APP_ENV == 'development':
        resolved_port = _resolve_dev_port(preferred_port)

    os.environ[RUNTIME_PORT_ENV] = str(resolved_port)
    return resolved_port


if __name__ == '__main__':
    # 运行应用
    port = app.config.get('PORT', 5678)
    debug = app.config.get('DEBUG', True)
    port = _resolve_runtime_port(port)
    
    print(f"Starting SimpleCountingAPP Backend on port {port}")
    print(f"Environment: {APP_ENV}")
    print(f"Debug mode: {debug}")
    
    app.run(host='0.0.0.0', port=port, debug=debug)
