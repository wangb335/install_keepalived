# 🚀 Keepalived 自动安装配置工具

> 这是一个用于自动安装和配置 Keepalived 的工具，帮助您快速搭建高可用服务环境。通过简单的配置，即可实现服务的故障自动转移，确保业务连续性。本工具默认采用**双BACKUP模式**，这是经过实践验证的最稳定高可用方案。

## 🔍 高可用模式对比

### 场景分析

| 场景 | 配置模式 | 现象 | 影响 |
|------|---------|------|------|
| 1️⃣ | 主备模式（无nopreempt） | 主路宕机后恢复时会抢夺VIP | 业务停机3-5秒以上 |
| 2️⃣ | 主备模式（有nopreempt） | 主路恢复后抢夺VIP，备路让出后又抢回 | VIP出现3次丢失，服务不稳定 |
| 3️⃣ | 双BACKUP模式（有nopreempt） | 一路宕机后恢复不会抢夺VIP | VIP稳定，无丢包现象 |

### ✅ 最佳实践

**双BACKUP + 权重判定 + 不争夺模式（nopreempt）= 最稳定的双机热备方案**

> 💡 **为什么选择双BACKUP模式？**  
> 在传统主备模式中，无论是否设置nopreempt参数，当主节点恢复时都会尝试抢回VIP，导致服务短暂中断。而双BACKUP模式下，节点仅通过权重决定VIP归属，一旦VIP稳定在某节点上，即使高权重节点恢复也不会抢夺，避免了不必要的服务切换。

## 📋 功能特点

- 🔄 **自动安装** - 检测并安装 Keepalived
- ⚙️ **自动配置** - 根据配置文件生成 Keepalived 配置
- 🔍 **健康检查** - 支持 HTTP 服务和网关连通性检查
- 🔔 **状态通知** - 集成飞书通知，实时推送状态变更信息
- 🛡️ **高可用保障** - 通过 VIP 漂移确保服务连续性

---

## 🛠️ 安装要求

- CentOS/RHEL 系统
- 具有 root 或 sudo 权限
- 网络连接（用于安装软件包）
- 两台或更多服务器（用于组建高可用集群）

## 📦 快速开始

### 🔗 获取代码

```bash
# 克隆仓库
git clone https://github.com/wangb335/install_keepalived.git

# 进入项目目录
cd install_keepalived
```

> 📌 GitHub仓库地址: [https://github.com/wangb335/install_keepalived](https://github.com/wangb335/install_keepalived)

### 1️⃣ 配置参数

编辑 `conf.ini` 文件，设置以下参数(一份配置，两台服务器共用)：

```ini
#中文服务器，飞书卡票调用
server_name=abc服务
# 路由器ID，集群内唯一标识，新集群必须更换
ROUTER_ID="abc"
# 飞书接口(接收飞书卡片消息)
FeiShu_API="abc-abc-abc"
# VIP地址
VIP=192.168.99.99
# 健康检查地址
Health_Check=http://localhost:8080/health
#Master IP
master_ip=192.168.99.97
#Slave IP
slave_ip=192.168.99.98
```

### 2️⃣ 执行安装脚本

```bash
# 赋予执行权限
chmod +x install.sh script/*.sh

# 在主节点上执行安装
./install.sh

# 在备节点上执行安装
./install.sh
```

### 3️⃣ 使用说明

1. **双节点部署**：
   - 在两台服务器上分别执行安装脚本
   - 脚本会自动检测本机IP并确定角色(主/备)
   - 默认采用双BACKUP模式，通过权重区分优先级

2. **配置说明**：
   - `master_ip` 和 `slave_ip` 必须正确配置，脚本根据这些值判断本机角色
   - `VIP` 必须与服务器在同一网段，且未被占用
   - `Health_Check` 可选，用于检测本地服务健康状态

3. **验证部署**：

   ```bash
   # 检查VIP是否生效
   ip addr show

   # 测试VIP连通性
   ping 192.168.99.99

   # 查看Keepalived状态
   systemctl status keepalived
   ```

4. **故障测试**：
   - 模拟主节点故障：在主节点上执行 `systemctl stop keepalived`
   - 观察VIP是否自动漂移到备节点
   - 恢复主节点：在主节点上执行 `systemctl start keepalived`
   - 验证VIP稳定性：由于采用双BACKUP模式，VIP应保持在备节点上不漂移

---

## 📊 配置文件说明

| 参数 | 说明 | 示例 |
|------|------|------|
| server_name | 服务名称，用于告警通知 | abc服务 |
| ROUTER_ID | 路由器ID，集群内唯一标识 | "abc" |
| FeiShu_API | 飞书机器人 Webhook 地址 | "abc-abc-abc" |
| VIP | 虚拟IP地址 | 192.168.99.99 |
| Health_Check | 健康检查URL（可选） | <http://localhost:8080/health> |
| master_ip | 主服务器IP | 192.168.99.97 |
| slave_ip | 备服务器IP | 192.168.99.98 |

## 🔧 辅助脚本功能

### server_check.sh

| 函数 | 说明 |
|------|------|
| check() | 检查HTTP服务健康状态和网关连通性 |
| true() | 欺骗模式，始终返回成功，保留VIP |

### FeiShu.sh

发送不同类型的飞书通知：

| 状态 | 颜色 | 说明 |
|------|------|------|
| master | 🟢 绿色 | 角色变更为主服务器 |
| backup | 🟠 橙色 | 角色变更为备用服务器 |
| fault | 🔴 红色 | 服务失败通知 |
| stop | 🔴 红色 | 服务停止通知 |

---

## 🔄 工作流程

```mermaid
graph TD
    A[开始安装] --> B{检查是否已安装Keepalived}
    B -->|是| C[备份当前配置]
    B -->|否| D[安装Keepalived]
    D --> C
    C --> E[加载conf.ini配置]
    E --> F[判断本机角色]
    F --> G[生成Keepalived配置]
    G --> H[复制辅助脚本]
    H --> I[重启Keepalived服务]
    I --> J[结束]
    
    K[健康检查] --> L{检查类型}
    L -->|check| M[HTTP检查 + 网关检查]
    L -->|true| N[欺骗模式]
    
    O[状态变更] --> P[发送飞书通知]
    P --> Q[检测VIP状态]
    Q --> R[格式化消息]
    R --> S[调用飞书API]
```

## ⚠️ 注意事项

- **重要**: 确保 master_ip 和 slave_ip 与实际服务器IP一致
- **重要**: 虚拟IP(VIP)必须与服务器在同一网段
- **提示**: 如不需要健康检查，可将 Health_Check 留空
- **提示**: 飞书通知需要正确配置 FeiShu_API

---

## 🔍 故障排查

- 检查 Keepalived 服务状态: `systemctl status keepalived`
- 查看日志: `journalctl -u keepalived`
- 检查VIP是否生效: `ip addr show`
- 测试飞书通知: `sh /etc/keepalived/script/FeiShu.sh "测试" "您的飞书API" "master" "192.168.99.99"`

## 📝 示例输出

成功安装后，您将看到类似以下输出：

```
Keepalived 安装完成
配置文件已生成: /etc/keepalived/keepalived.conf
服务已启动
```

检查VIP状态:

```
$ ip addr show
...
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc pfifo_fast state UP group default qlen 1000
    link/ether 52:54:00:82:b9:7d brd ff:ff:ff:ff:ff:ff
    inet 192.168.99.97/24 brd 192.168.99.255 scope global noprefixroute eth0
       valid_lft forever preferred_lft forever
    inet 192.168.99.99/24 scope global secondary eth0:1
       valid_lft forever preferred_lft forever
...
```
