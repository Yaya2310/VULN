#!/bin/bash

# ==============================================================================
# SCRIPT D'INSTALLATION DES PROTECTIONS (NGINX + SSL + SECURITY HEADERS)
# TP Sécurité Web - BunkerGround
# ==============================================================================

echo "[+] Début de l'installation des protections..."

# 1. Mise à jour et installation des paquets
sudo apt update
sudo apt install nginx libnginx-mod-security2 openssl -y

# 2. Création des répertoires pour les certificats
sudo mkdir -p /etc/nginx/ssl

# 3. Génération du certificat auto-signé pour *.training.bunkerground.com
echo "[+] Génération des certificats SSL..."
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/nginx/ssl/bunkerground.key \
    -out /etc/nginx/ssl/bunkerground.crt \
    -subj "/C=FR/ST=Paris/L=Paris/O=BunkerGround/CN=*.training.bunkerground.com"

# 4. Configuration de la zone de Rate Limiting dans nginx.conf
echo "[+] Configuration du Rate Limiting global..."
if ! grep -q "limit_req_zone" /etc/nginx/nginx.conf; then
    sudo sed -i '/http {/a \    limit_req_zone $binary_remote_addr zone=mylimit:10m rate=10r/s;' /etc/nginx/nginx.conf
fi

# 5. Création de la configuration Nginx pour Juice Shop
echo "[+] Configuration du proxy Juice Shop..."
sudo bash -c 'cat <<EOF > /etc/nginx/sites-available/juice-shop
server {
    listen 80;
    server_name juice.training.bunkerground.com;
    return 301 https://\$host\$request_uri;
}

server {
    listen 443 ssl;
    server_name juice.training.bunkerground.com;

    ssl_certificate /etc/nginx/ssl/bunkerground.crt;
    ssl_certificate_key /etc/nginx/ssl/bunkerground.key;

    # Headers de Sécurité
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Frame-Options "SAMEORIGIN";
    add_header X-Content-Type-Options "nosniff";
    add_header Content-Security-Policy "default-src \x27self\x27; script-src \x27self\x27 \x27unsafe-inline\x27; style-src \x27self\x27 \x27unsafe-inline\x27; img-src \x27self\x27 data:;";

    location / {
        limit_req zone=mylimit burst=20 nodelay;
        proxy_pass http://localhost:3000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF'

# 6. Création de la configuration Nginx pour DVWA
echo "[+] Configuration du proxy DVWA..."
sudo bash -c 'cat <<EOF > /etc/nginx/sites-available/dvwa
server {
    listen 80;
    server_name dvwa.training.bunkerground.com;
    return 301 https://\$host\$request_uri;
}

server {
    listen 443 ssl;
    server_name dvwa.training.bunkerground.com;

    ssl_certificate /etc/nginx/ssl/bunkerground.crt;
    ssl_certificate_key /etc/nginx/ssl/bunkerground.key;

    # Headers de Sécurité
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Frame-Options "SAMEORIGIN";
    add_header X-Content-Type-Options "nosniff";

    location / {
        limit_req zone=mylimit burst=20 nodelay;
        proxy_pass http://localhost:8080;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF'

# 7. Activation des sites et redémarrage de Nginx
echo "[+] Activation des configurations..."
sudo ln -sf /etc/nginx/sites-available/juice-shop /etc/nginx/sites-enabled/
sudo ln -sf /etc/nginx/sites-available/dvwa /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default

# 8. Test de configuration et redémarrage
sudo nginx -t
sudo systemctl restart nginx

echo "[***] INSTALLATION TERMINÉE [***]"
echo "Accès Juice Shop : https://juice.training.bunkerground.com"
echo "Accès DVWA : https://dvwa.training.bunkerground.com"
echo "[!] N'oubliez pas d'ajouter ces domaines dans votre /etc/hosts si nécessaire."
