from flask import Flask, request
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
    # Initialisation d'une base de données factice
    conn = sqlite3.connect('database.db')
    conn.execute('CREATE TABLE IF NOT EXISTS users (id INTEGER, username TEXT)')
    conn.execute('INSERT INTO users VALUES (1, "admin"), (2, "homer")')
    conn.commit()
    conn.close()
    
    app.run(debug=True, port=5000)
