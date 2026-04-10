# Guide Complet : Commandes et Exploitation pour le TP Sécurité Web

Ce document contient les instructions de connexion, les commandes de déploiement et les méthodes d'exploitation pour votre rapport de TP.

---

## 1. Connexion aux environnements

### Juice Shop
*   **Adresse** : `http://localhost:3000`
*   **Premiers pas** : 
    1.  Ouvrez l'URL dans votre navigateur.
    2.  Fermez le tutoriel "Welcome Banner".
    3.  Allez dans "Account" > "Login".

### DVWA (Damn Vulnerable Web Application)
*   **Adresse** : `http://localhost:8080`
*   **Identifiants par défaut** : 
    *   **Username** : `admin`
    *   **Password** : `password`
*   **Initialisation** : Lors de la première connexion, cliquez sur le bouton **"Create / Reset Database"** en bas de la page pour activer l'application.
*   **Niveau de sécurité** : Allez dans l'onglet **"DVWA Security"** et réglez-le sur **"Low"** pour commencer vos tests.

---

## 2. Déploiement (Docker)

```bash
# Lancement de Juice Shop
docker run --rm -d -p 3000:3000 bkimminich/juice-shop

# Lancement de DVWA
docker run --rm -d -p 8080:80 vulnerables/web-dvwa
```

---

## 3. Méthodologie Pas à Pas : Quoi faire concrètement ?

Pour chaque faille, suivez ce cycle dans votre rapport :

### Étape A : L'exploitation (L'Attaque)
1.  **Ouvrez l'application** (ex: Juice Shop).
2.  **Utilisez le payload** (le code d'attaque) dans le champ correspondant (barre de recherche, login, URL).
3.  **Vérifiez le succès** : Si vous êtes connecté sans mot de passe ou si une alerte apparaît, l'attaque a réussi.
4.  **CAPTURE D'ÉCRAN** : Prenez une capture du résultat pour prouver la vulnérabilité.

### Étape B : La Protection
1.  Installez et configurez **Nginx** en reverse proxy (voir section 5).
2.  Activez **ModSecurity** en mode "Blocking" (`SecRuleEngine On`).
3.  Redémarrez les services : `sudo systemctl restart nginx`.

### Étape C : La Vérification (La Défense)
1.  Revenez sur l'application via le port protégé (ou l'URL configurée).
2.  **Réutilisez exactement le même payload**.
3.  **Vérifiez le blocage** : Vous devriez recevoir une page blanche ou une erreur **403 Forbidden**.
4.  **CAPTURE D'ÉCRAN** : Prenez une capture de l'erreur 403 pour prouver que la protection fonctionne.

---

## 4. Détails des Failles (Payloads à tester)

### Juice Shop
*   **Injection SQL (Login)** : Email = `admin@juice-sh.op'--` | Password = n'importe quoi.
*   **XSS (Search)** : Tapez `<iframe src="javascript:alert('xss')"></iframe>` dans la barre de recherche.
*   **Accès Admin** : Tapez manuellement `http://localhost:3000/#/administration` dans l'URL.
*   **Exposition FTP** : Tapez `http://localhost:3000/ftp` pour voir les fichiers confidentiels.

### DVWA (Niveau Low)
*   **Command Injection** : Tapez `127.0.0.1; cat /etc/passwd` dans la case "IP address".
*   **File Inclusion** : Changez l'URL en `?page=../../../../../../etc/passwd`.
*   **SQL Injection** : Tapez `1' OR '1'='1` dans le champ "User ID".

---

## 5. Commandes de Protection (Nginx + ModSecurity)

### Installation
```bash
sudo apt update && sudo apt install nginx libnginx-mod-security2 -y
```

### Configurer HTTPS (Auto-signé)
```bash
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout /etc/ssl/private/nginx-selfsigned.key -out /etc/ssl/certs/nginx-selfsigned.crt
```

### Activer ModSecurity (LE PLUS IMPORTANT)
Éditez le fichier `/etc/nginx/modsecurity/modsecurity.conf` :
```bash
# Remplacez "DetectionOnly" par "On" pour bloquer les attaques
sudo sed -i 's/SecRuleEngine DetectionOnly/SecRuleEngine On/' /etc/nginx/modsecurity/modsecurity.conf
```

### Redémarrer
```bash
sudo nginx -t && sudo systemctl restart nginx
```

---

## 6. Pour le rapport (Collecte de preuves)

Utilisez ces commandes pour voir ce qui se passe "sous le capot" :
```bash
# Voir en temps réel les attaques que ModSecurity bloque
sudo tail -f /var/log/nginx/error.log | grep "ModSecurity"

---

## 7. VÉRIFICATION : Commandes pour PROUVER le blocage

Pour votre rapport, vous devez prouver que le serveur bloque les attaques. Utilisez ces commandes `curl` qui permettent de voir le code de réponse HTTP (ex: 403 Forbidden).

### A. Preuve de blocage d'Injection SQL
```bash
# Test sur Juice Shop via le proxy Nginx (HTTPS)
# L'option -I affiche uniquement les en-têtes (Headers)
# L'option -k ignore l'avertissement du certificat auto-signé
curl -Ik "https://juice.training.bunkerground.com/rest/products/search?q=apple'--"
```
*   **Résultat attendu** : `HTTP/1.1 403 Forbidden` (votre protection fonctionne !)
*   **Résultat si non protégé** : `HTTP/1.1 200 OK`

### B. Preuve de blocage XSS
```bash
curl -Ik "https://juice.training.bunkerground.com/?name=<script>alert(1)</script>"
```
*   **Résultat attendu** : `HTTP/1.1 403 Forbidden`

### C. Preuve de blocage du Rate Limiting (Trop de requêtes)
```bash
# On envoie 10 requêtes très vite
for i in {1..10}; do curl -Ik https://juice.training.bunkerground.com/; done
```
*   **Résultat attendu** : Vous devriez voir plusieurs `HTTP/1.1 429 Too Many Requests` ou `503 Service Unavailable` selon votre config.

### D. Preuve via les Logs (Capturez ce texte !)
```bash
# Affiche la dernière attaque bloquée avec le détail de la règle ModSecurity
sudo grep "ModSecurity: Access denied" /var/log/nginx/error.log | tail -n 1
```
```
