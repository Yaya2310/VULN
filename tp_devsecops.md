# Guide TP DevSecOps : GitHub, CodeQL, Dependabot et CTFd (Version Windows)

Ce document contient toutes les commandes adaptées pour **Windows (PowerShell)**, les configurations et codes sources nécessaires.

---

## Étape 1 : Mise en place de l'environnement GitHub

### 1.1. Préparation du projet local
Dans votre dossier `vuln` (ou un nouveau dossier), créez les fichiers suivants pour avoir une base de projet.

#### A. Application Flask Vulnérable (`app.py`)
Ce code contient une **SQL Injection** et une **Command Injection** pour que CodeQL puisse les détecter.

```python
from flask import Flask, request, render_template_string
import sqlite3
import os

app = Flask(__name__)

# Route vulnérable à l'Injection SQL
@app.route('/user')
def get_user():
    user_id = request.args.get('id')
    conn = sqlite3.connect('database.db')
    cursor = conn.cursor()
    # ATTENTION : Requête non sécurisée (Injection SQL possible)
    query = f"SELECT username FROM users WHERE id = {user_id}"
    cursor.execute(query)
    user = cursor.fetchone()
    return f"Utilisateur : {user[0]}" if user else "Non trouvé"

# Route vulnérable à la Command Injection
@app.route('/ping')
def ping():
    hostname = request.args.get('host')
    # ATTENTION : Sur Windows, on utilise '-n 1' au lieu de '-c 1'
    command = "ping -n 1 " + hostname
    response = os.popen(command).read()
    return f"<pre>{response}</pre>"

if __name__ == '__main__':
    app.run(debug=True, port=5000)
```

#### B. Dépendances Obsolètes (`requirements.txt`)
Utilisez des versions anciennes pour que **Dependabot** lève des alertes.

```text
Flask==1.1.2
requests==2.18.4
jinja2==2.11.2
```

### 1.2. Initialisation Git et Push vers GitHub
Remplacez `VOTRE_NOM_UTILISATEUR` et `VOTRE_DEPOT` par vos vraies informations.

```bash
# Initialiser le dépôt
git init

# Ajouter les fichiers
git add .
git commit -m "Initial commit with vulnerable app"

# Lier à votre dépôt GitHub distant
git remote add origin https://github.com/VOTRE_NOM_UTILISATEUR/VOTRE_DEPOT.git

# Pousser le code (Si vous utilisez PowerShell, ces commandes sont identiques)
git push -u origin main
```

> [!NOTE]
> Si vous n'avez pas encore configuré votre email/nom sur git, faites-le d'abord avec :
> `git config --global user.email "vostre@email.com"`
> `git config --global user.name "Votre Nom"`

---

## Étape 2 : Intégration d'outils de sécurité automatisée

### 2.1. Configuration de CodeQL (SAST)
Créez le fichier suivant dans votre projet : `.github/workflows/codeql.yml`

```yaml
name: "CodeQL Analysis"

on:
  push:
    branches: [ "main" ]
  pull_request:
    branches: [ "main" ]
  schedule:
    - cron: '30 1 * * 1'

jobs:
  analyze:
    name: Analyze
    runs-on: ubuntu-latest
    permissions:
      actions: read
      contents: read
      security-events: write

    strategy:
      fail-fast: false
      matrix:
        language: [ 'python' ]

    steps:
    - name: Checkout repository
      uses: actions/checkout@v3

    - name: Initialize CodeQL
      uses: github/codeql-action/init@v2
      with:
        languages: ${{ matrix.language }}

    - name: Perform CodeQL Analysis
      uses: github/codeql-action/analyze@v2
```

### 2.2. Activation de Dependabot (SCA)
Créez le fichier suivant : `.github/dependabot.yml`

```yaml
version: 2
updates:
  - package-ecosystem: "pip"
    directory: "/"
    schedule:
      interval: "weekly"
```

---

## Étape 3 : Sensibilisation par la pratique (CTF)

### 3.1. Déploiement de la plateforme CTFd
Utilisez Docker pour lancer rapidement CTFd sur votre machine locale ou un serveur.

```bash
# Commande simple pour lancer CTFd
docker run -p 8000:8000 -it ctfd/ctfd
```
L'interface sera accessible sur `http://localhost:8000`.

### 3.2. Challenges à mettre en place
Voici les éléments à fournir pour les 3 challenges demandés :

| Challenge | Type | Description / Instruction |
| :--- | :--- | :--- |
| **Simple SQLi** | Web | "Trouvez le flag caché dans la table `flags` en utilisant une injection sur le paramètre `id`." |
| **File Upload** | Web | "Le serveur accepte les images... mais peut-être pas que ça ? Tentez d'uploader un shell PHP ou Python." |
| **RCE (Ping)** | Web | "L'outil de diagnostic réseau est mal sécurisé. Essayez d'exécuter `cat flag.txt` via l'entrée host." |

---

## Validation et Rapport (Ce qu'il faut montrer)

1.  **CodeQL** : Allez dans l'onglet **Security > Code scanning alerts** de votre dépôt GitHub. Vous devriez voir les alertes concernant `os.popen` et l'injection SQL.
2.  **Dependabot** : Allez dans **Security > Dependabot**. Vous devriez voir des alertes sur les vieilles versions de Flask et Request.
3.  **Actions** : Montrez que le pipeline passe au vert (ou rouge si configuré pour échouer en cas de vulnérabilité).
4.  **CTFd** : Prenez une capture d'écran du tableau de bord avec vos 3 challenges créés.
