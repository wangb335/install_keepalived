#!/bin/bash
check() {
    #curl健康检查地址
    health_monit_url=http://${1}
    # 超时时间
    TIMEOUT=3
    # 次数
    RETRY=4

    # 监测服务http code返回码200
    if [[ $(curl -s -o /dev/null -w "%{http_code}" --connect-timeout $TIMEOUT ${health_monit_url}) -eq 200 ]]; then
        echo -e "\033[1;32m服务正常\033[0m"
    else
        # 异常信号
        exit 1
    fi

    # 获取网关地址
    GATEWAY=$(ip route show | awk '/default/ {print $3}')
    # ping 网关地址
    if ping -4 -c $RETRY ${GATEWAY} >/dev/null; then
        echo -e "\033[1;32m网关:${GATEWAY} 正常\033[0m"
    else
        # 异常信号
        exit 1
    fi

    exit 0
}

true() {
    echo -e "\033[1;32m当前为欺骗模式,保留VIP,\033[0m"
    exit 0
}

#网址健康检查失败，返回1，网关无法ping通，返回1，正常返回0
check ${1}

#永远返回0，不进行健康检查，vip永远存在，vip多业务使用场景停服务前，vip不会漂移
# true ${1}