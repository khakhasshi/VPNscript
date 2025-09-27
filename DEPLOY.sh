#!/bin/bash  
set -e

echo "=============================="  
echo " 🚀 VLESS + Clash 一键部署脚本"  
echo "=============================="

# 输入公网 IP  
read -p "请输入服务器公网IP: " SERVER_IP

# 安装依赖  
apt update -y  
apt install -y curl wget unzip nginx

# 安装 V2Ray (fhs)  
bash <(curl -L https://github.com/v2fly/fhs-install-v2ray/raw/master/install-release.sh)

# 生成 UUID  
UUID=$(cat /proc/sys/kernel/random/uuid)

# 写入 V2Ray 配置  
cat > /usr/local/etc/v2ray/config.json <<EOF  
{  
  "inbounds": [  
    {  
      "port": 443,  
      "protocol": "vless",  
      "settings": {  
        "clients": [  
          {  
            "id": "$UUID",  
            "level": 0,  
            "email": "user@example.com"  
          }  
        ],  
        "decryption": "none"  
      },  
      "streamSettings": {  
        "network": "ws",  
        "wsSettings": {  
          "path": "/vless"  
        },  
        "security": "none"  
      }  
    }  
  ],  
  "outbounds": [  
    {  
      "protocol": "freedom",  
      "settings": {}  
    }  
  ]  
}  
EOF

# 写入 Clash 订阅文件  
mkdir -p /var/www/html  
cat > /var/www/html/sub.yaml <<EOF  
proxies:  
  - name: "VLESS-Proxy"  
    type: vless  
    server: $SERVER_IP  
    port: 443  
    uuid: $UUID  
    network: ws  
    tls: false  
    udp: true  
    ws-opts:  
      path: /vless

proxy-groups:  
  - name: "auto"  
    type: select  
    proxies:  
      - VLESS-Proxy  
EOF

# 开放防火墙（安全组也要开放 443）  
ufw allow 443/tcp || true  
ufw allow 80/tcp || true

# 启动服务  
systemctl restart v2ray  
systemctl enable v2ray  
systemctl restart nginx  
systemctl enable nginx

echo "=============================="  
echo "✅ 部署完成！Clash 订阅地址如下："  
echo "http://$SERVER_IP/sub.yaml"  
echo "UUID: $UUID"  
echo "WebSocket Path: /vless"  
echo "TLS: false"  
echo "端口: 443"  
echo "=============================="