#!/bin/bash
#keepalived 告警飞书
#告警事件类型:fault(重启等),stop(停止服务)
#sh FeiShu.sh "应用名称" "飞书地址" "服务代码" "虚拟IP"
#sh FeiShu.sh app b92d8183-c954-4478-925e-66d305c750c3 stop 192.168.1.88

#本机IP
local_ip_add=$(echo -e $(/sbin/ip a | grep -w 'inet' | grep -v '127.0.0.1' | awk '{print $2}' | cut -d '/' -f 1) | sed 's/ /、/')

vip=${4}
ping -c 4 ${vip} &>/dev/null
if [ "$?" -eq '0' ]; then
    c_vip="**本实例虚拟IP:**\n**<font color='green'>${vip}</font>**\n\n**详情:**\n虚拟IP地址Ping监测**<font color='green'>【成功】</font>**"
else
    c_vip="**本实例虚拟IP:**\n**<font color='green'>${vip}</font>**\n\n**详情:**\n高危:虚拟IP地址Ping监测**<font color='red'>【失败】\n</font>**应用可能已彻底停止!!!"
fi

#备注
notes="\n本机ip地址:【${local_ip_add}】\n脚本文件:【${0}】"
ctime="**通知时间:**【$(date "+%Y-%m-%d_%H-%M-%S" | cut -b 1-23)】"

#发送飞书消息标题
if [ "${3}" == "master" ]; then
    title="【告警】服务${1}角色变更为Master通知"
    title_color="indigo"
    #发送飞书消息内容
    content="**通知详情:**【keepalived服务监测**<font color='green'>【${1}】</font>**角色变更为</font>**<font color='green'> Master </font>**通知\n当前节点正在承载该应用】"
elif [ "${3}" == "backup" ]; then
    title="【告警】服务${1}角色变更为Backup通知"
    title_color="orange"
    #发送飞书消息内容
    content="**通知详情:**【keepalived服务监测**<font color='green'>【${1}】</font>**角色变更为</font>**<font color='green'> Backup </font>**通知\n当前节点未承载该应用】"
elif [ "${3}" == "fault" ]; then
    title="【告警】服务${1}失败通知"
    title_color="red"
    #发送飞书消息内容
    content="**通知详情:**【keepalived服务监测**<font color='green'>【${1}】</font><font color='red'>失败</font>**通知\n请手动检查服务详情】"
elif [ "${3}" == "stop" ]; then
    title="【告警】服务${1}停止通知"
    title_color="red"
    #发送飞书消息内容
    content="**通知详情:**【keepalived服务监测**<font color='green'>【${1}】</font><font color='red'>已停止</font>**\n当前高可用服务状态已切换为【单点】,请尽快恢复,避免服务单点故障】"
else
    title_color="red"
    title="未知标题"
    content="echo \$3:${3}"
fi

message="${ctime}\n\n${content}\n\n${c_vip}"
#飞书地址
#公司
#FeiShu_API="https://open.feishu.cn/open-apis/bot/v2/hook/f8448771-d192-433c-ab92-e520c8bd8b3e"

#飞书接口测试
#FeiShu_API="https://open.feishu.cn/open-apis/bot/v2/hook/b92d8183-c954-4478-925e-66d305c750c3"

#飞书机器人地址
if [ "$(echo ${2} | grep -c https)" -eq '1' ]; then
    FeiShu_API="${2}"
else
    FeiShu_API="https://open.feishu.cn/open-apis/bot/v2/hook/${2}"
fi

#发送飞书消息
function Feishu_Message() {

    curl -X POST "${FeiShu_API}" -H "Content-Type: application/json" -d '{
  "msg_type": "interactive",
  "card": {
    "config": {
      "wide_screen_mode": true
    },
    "elements": [
      {
        "tag": "column_set",
        "flex_mode": "none",
        "background_style": "grey",
        "columns": [
          {
            "tag": "column",
            "width": "weighted",
            "weight": 1,
            "vertical_align": "top",
            "elements": [
              {
                "tag": "markdown",
                "content": "'"${message}\n\n<at id=all></at>"'"
              }
            ]
          }
        ]
      },
      {
        "tag": "hr"
      },
      {
        "elements": [
          {
            "content": "'"${notes}"'",
            "tag": "lark_md"
          }
        ],
        "tag": "note"
      }
    ],
    "header": {
      "title": {
        "content": "'"${title}"'",
        "tag": "plain_text"
      },
      "template": "'"${title_color}"'"
    }
  }
}'
    #>/dev/null 2>&1
}

Feishu_Message

