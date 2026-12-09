#!/bin/sh
# client-1 (Alpine): IP-adres, gateway en DNS instellen, daarna curl en lynx installeren
sudo ip addr flush dev eth0
sudo ip addr add 10.123.0.253/24 dev eth0
sudo ip link set eth0 up
sudo ip route add default via 10.123.0.1
printf 'nameserver 10.17.248.11\nnameserver 10.17.248.12\n' | sudo tee /etc/resolv.conf
ping -c 2 10.123.0.1 && nslookup github.com
sudo apk update && sudo apk add curl lynx
