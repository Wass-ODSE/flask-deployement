# Automated Deployment of Flask Applications

Twee Flask-applicaties die automatisch vanuit GitHub op een Linux-server (`ubuntu-te`, 10.123.0.254)
in een CML-netwerk worden gedeployed: **deel 1 met Python venv**, **deel 2 met Docker**.

| Applicatie        | Beschrijving                          | Interne poort | Externe poort (static PAT) |
|-------------------|---------------------------------------|---------------|----------------------------|
| `flask_app`       | Infopagina (hostname, IP, tijd), `/health`, `/api/info` | 5050 | 50505 |
| `flask_app_login` | Loginformulier + dashboard (sessie)   | 5051          | 50506                      |

Demo-login voor `flask_app_login`: **student / cisco123** (aanpasbaar via `APP_USER` / `APP_PASSWORD`).

## Structuur

```
flask_app/              app.py, templates/, static/, requirements.txt, Dockerfile, .dockerignore
flask_app_login/        app.py, templates/, static/, requirements.txt, Dockerfile, .dockerignore
scripts/
  prep_venv.sh               deel 1: folders, venv, dependencies uit requirements.txt
  start_venv_apps.sh         deel 1: oude processen stoppen, beide apps starten (nohup)
  stop_venv_apps.sh          deel 1: beide apps stoppen
  deploy_venv_from_labvm.sh  deel 1: vanuit LABVM -> git pull + prep + start op de server
  prep_docker.sh             deel 2: folders, Docker installeren, service starten, testen
  deploy_docker.sh           deel 2: prep + git pull + build + oude containers vervangen
  deploy_docker_from_labvm.sh deel 2: vanuit LABVM het docker-deploy-script op de server uitvoeren
router/router-1.cfg     Dynamic NAT (PAT) + static PAT op router-1
tests/e2e_test.sh       end-to-end test (intern + extern)
```

## Netwerk (CML)

```
pc/devbox (VPN) ── ext-conn-0 ── unmanaged-switch-0 ── E0/0 10.10.20.1 router-1 E0/1 10.123.0.1
                                                                  │
                                                          SW2 (10.123.0.251)
                                      ┌───────────────────────────┼───────────────┐
                               server-1 .252                client-1 .253    ubuntu-te .254
```

Configureer router-1 met `router/router-1.cfg` (vast IP 10.10.20.1, default route naar 10.10.20.254, PAT, static PAT),
SW2 met `router/SW2.cfg`, ubuntu-te met `router/ubuntu-te-netplan.yaml`, client-1 met `router/client-1-alpine.sh`.
Zie `LAB_STAPPEN.md` voor de volledige volgorde. Port 5050 is in CML gereserveerd, daarom gebruiken
we extern 50505 (flask_app), 50506 (flask_app_login) en 2222 (SSH naar ubuntu-te).

## Deel 1 – Python venv

Manueel op de server:

```bash
sudo apt update && sudo apt install -y git python3 python3-pip python3-venv
git clone https://github.com/GITHUB-GEBRUIKER/flask-deployment.git ~/flaskapps/src
bash ~/flaskapps/src/scripts/prep_venv.sh
bash ~/flaskapps/src/scripts/start_venv_apps.sh
```

Geautomatiseerd vanuit LABVM:

```bash
export REPO_URL=https://github.com/GITHUB-GEBRUIKER/flask-deployment.git
./scripts/deploy_venv_from_labvm.sh cisco@10.10.20.1 2222
```

Stoppen: `bash ~/flaskapps/src/scripts/stop_venv_apps.sh`. Logs: `~/flaskapps/logs/`.

## Deel 2 – Docker

Stop eerst de venv-apps (poorten vrijmaken), dan vanuit LABVM:

```bash
export REPO_URL=https://github.com/GITHUB-GEBRUIKER/flask-deployment.git
./scripts/deploy_docker_from_labvm.sh cisco@10.10.20.1 2222
```

Het script voert op de server uit: prep-script → `git pull` → `docker build` → oude containers
`docker rm -f` → `docker run -d --restart unless-stopped -p 5050:5050 / -p 5051:5051`.

Handige commando's: `sudo docker ps`, `sudo docker logs flask-app`, `sudo docker restart flask-app-login`.

## Testen

```bash
./tests/e2e_test.sh 10.123.0.254                    # intern (vanaf client-1 of de server)
./tests/e2e_test.sh 10.123.0.254 10.10.20.1 # intern + extern
```

## Nieuwe versie uitrollen

Wijzig de code, `git commit` + `git push`, en voer het deploy-script opnieuw uit. Het script haalt de
laatste commit op, bouwt nieuwe images en vervangt de containers.
