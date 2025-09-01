#!/bin/bash
if [ "$(rpm -qa | grep -c keepalived)" -eq '0' ]; then
  yum -y install keepalived
  #备份默认配置文件
  mv /etc/keepalived/keepalived.conf /etc/keepalived/keepalived.conf_$(date "+%Y-%m-%d_%H:%M:%S.%N" | cut -b 1-23)
else
  #备份当前配置文件
  cp /etc/keepalived/keepalived.conf /etc/keepalived/keepalived.conf_$(date "+%Y-%m-%d_%H:%M:%S.%N" | cut -b 1-23)
fi

#加载全局配置文件
source ./conf.ini

# 从当前配置文件中获取标签值
MAX_LABEL=$(grep 'scope global label' /etc/keepalived/keepalived.conf | awk -F '#' '{print $1}' | awk -F: '{print $NF}' | sort -n | tail -1)
# 定义新标签
NEW_LABEL=$((MAX_LABEL + 1))
# MASTER、BACKUP，角色全为BACKUP，不争夺VIP
STATE="BACKUP"

########################################################################################################################################
#根据本机IP判断角色类型
if [ "$(ip a | grep -c ${master_ip})" -eq '1' ]; then
  # 权重值
  PRIORITY="100"
  # 获取本机网卡名称
  INTERFACE=$(ip addr | grep -B 2 ${master_ip} | head -n 1 | awk -F: '{ print $2 }' | tr -d [:blank:])
elif [ "$(ip a | grep -c ${slave_ip})" -eq '1' ]; then
  # 权重值
  PRIORITY="50"
  # 获取本机网卡名称
  INTERFACE=$(ip addr | grep -B 2 ${slave_ip} | head -n 1 | awk -F: '{ print $2 }' | tr -d [:blank:])
fi

# keepalived配置文件路径
CONFIG_FILE="/etc/keepalived/keepalived.conf"

# 配置文件生成函数
function generate_config_file {
  cat <<EOF >>${CONFIG_FILE}
! Configuration File for keepalived # keepalived ${ROUTER_ID} 配置文件

global_defs {
  router_id ${ROUTER_ID} # 路由器ID
}

vrrp_script chk_${ROUTER_ID} {
  script "/etc/keepalived/script/server_check.sh ${Health_Check}" # 监控脚本,返回结果0成功,1失败
  interval 5 # 监控时间,每2s监测一次
  fall 3 # 失败尝试3次
  rise 1 # 成功尝试1次
}

vrrp_instance ${ROUTER_ID} {
  state ${STATE} # 设置为MASTER、BACKUP
  interface ${INTERFACE} # 监控网卡，网卡必须有接网线，可以对外网通信的
  virtual_router_id $(echo ${VIP} | awk -F '.' '{print $4}') # 主从需要在同一虚拟路由编号,最大255,必须为数字
  priority ${PRIORITY} # 权重值
  nopreempt # 不争夺VIP

  authentication {
    auth_type ${ROUTER_ID} # 加密
    auth_pass ${ROUTER_ID} # 密码
  }

  track_script {
    chk_${ROUTER_ID} # 执行上面定义的chk_server
  }

  virtual_ipaddress {
    ${VIP}/24 dev ${INTERFACE} scope global label ${INTERFACE}:${NEW_LABEL}  # Keppalived虚拟出来的VIP
  }

  notify_backup "/etc/keepalived/script/FeiShu.sh '${server_name}' '${FeiShu_API}' 'backup' '${VIP}'" # 备用通知
  notify_master "/etc/keepalived/script/FeiShu.sh '${server_name}' '${FeiShu_API}' 'master' '${VIP}'" # 主用通知
  notify_fault "/etc/keepalived/script/FeiShu.sh '${server_name}' '${FeiShu_API}' 'fault' '${VIP}'" # 故障通知
  notify_stop "/etc/keepalived/script/FeiShu.sh '${server_name}' '${FeiShu_API}' 'stop' '${VIP}'" # 停止通知
}
EOF
}

#辅助脚本
if [ ! -d /etc/keepalived/script ]; then
  \cp -rf script/ /etc/keepalived/
fi

# 生成配置文件
generate_config_file

# 重启keepalived服务
systemctl restart keepalived

