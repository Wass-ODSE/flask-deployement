#!/bin/sh
# server-1 (Tiny Core): IP-adres en gateway instellen
sudo ifconfig eth0 10.123.0.252 netmask 255.255.255.0 up
sudo route add default gw 10.123.0.1
printf 'nameserver 10.17.248.11\nnameserver 10.17.248.12\n' | sudo tee /etc/resolv.conf
ping -c 2 10.123.0.1
