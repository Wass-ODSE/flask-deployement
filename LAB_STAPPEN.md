# Stappenplan in het labo (CML-sandbox)

Verbind eerst je pc met de VPN van de sandbox, open CML in je browser en start het lab.
📸 = screenshot voor het portfolio.

## 0. GitHub ✅ (gedaan)
De code staat op https://github.com/Wass-ODSE/flask-deployement
📸 de repository op github.com

## 1. router-1 (console in CML)
`enable` → `configure terminal` → plak de inhoud van `router/router-1.cfg`.
```
show ip interface brief
show ip route
ping 10.10.20.254
telnet 1.1.1.1 80
```
Lukt `ping 10.10.20.254` niet? Zoek dan de juiste gateway van 10.10.20.0/24 op (vraag het eventueel aan de docent)
en pas de regel `ip route 0.0.0.0 0.0.0.0 <gateway>` aan.

## 2. SW2
Plak `router/SW2.cfg`. Controle: `ping 10.123.0.1`.

## 3. ubuntu-te (console)
```bash
ip a                     # ens2 moet 10.123.0.254/24 hebben
sudo nano /etc/netplan/50-cloud-init.yaml   # indien nodig: inhoud van router/ubuntu-te-netplan.yaml
sudo netplan apply
ping -c 3 10.123.0.1
curl -I https://github.com   # 📸 internet via Dynamic NAT (PAT); ping naar internet is geblokkeerd
sudo systemctl enable --now ssh
```
Let op: de sandbox blokkeert DNS naar 8.8.8.8/1.1.1.1. Gebruik de DNS-servers van de sandbox (10.17.248.11 en 10.17.248.12).

## 4. client-1 (Alpine) en server-1 (Tiny Core)
Voer de commando's uit `router/client-1-alpine.sh` en `router/server-1-tinycore.sh` uit.

## 5. Deel 1 – venv: deployment vanaf je pc
```bash
ssh -p 2222 cisco@10.10.20.1 "hostname"       # test SSH via static PAT
export REPO_URL=https://github.com/Wass-ODSE/flask-deployement.git
./scripts/deploy_venv_from_labvm.sh cisco@10.10.20.1 2222
```
📸 uitvoer van het script.
Tip: `ssh-copy-id -p 2222 cisco@10.10.20.1`, dan hoef je niet telkens je wachtwoord te typen.

## 6. Deel 1 – testen
```bash
# op client-1 (intern)
curl http://10.123.0.254:5050/health
lynx http://10.123.0.254:5051             # 📸
# op je pc (extern, via static PAT)
curl http://10.10.20.1:50505/health
curl http://10.10.20.1:50506/login
```
Open in je browser http://10.10.20.1:50505 en http://10.10.20.1:50506 → 📸
Op router-1: `show ip nat translations` → 📸

## 7. Deel 2 – Docker
```bash
ssh -p 2222 cisco@10.10.20.1 "bash ~/flaskapps/src/scripts/stop_venv_apps.sh"
./scripts/deploy_docker_from_labvm.sh cisco@10.10.20.1 2222     # 📸
ssh -p 2222 cisco@10.10.20.1 "sudo docker ps"                   # 📸
```
Test opnieuw zoals in stap 6 (📸 browser op http://10.10.20.1:50505).

## 8. Nieuwe versie uitrollen
Wijzig bv. de tekst in `flask_app/templates/index.html`, en daarna:
```bash
git commit -am "Versie 3.0" && git push
./scripts/deploy_docker_from_labvm.sh cisco@10.10.20.1 2222
```
📸 browser met de nieuwe versie.

## 9. Portfolio
Plak de 📸-screenshots in `docs/Portfolio_week9_Flask_Deployment.docx` op de rode
`[IN TE VULLEN IN HET LABO]`-plekken en vul je naam en groep in.
