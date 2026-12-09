#!/bin/sh
# client-1 (Alpine): IP-adres, gateway en DNS instellen, daarna curl en lynx installeren
sudo ip addr flush dev eth0
sudo ip addr add 10.123.0.253/24 dev eth0
sudo ip link set eth0 up
sudo ip route add default via 10.123.0.1
echo "nameserver 8.8.8.8" | sudo tee /etc/resolv.conf
ping -c 2 10.123.0.1 && ping -c 2 8.8.8.8
sudo apk update && sudo apk add curl lynx
