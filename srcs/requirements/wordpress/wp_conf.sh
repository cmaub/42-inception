#!/bin/bash

#3306 -> MariaDB (host/listen) Wordpress (client) -> DB
#9000 -> PHP-FPM (host/listen) Nginx (client) -> FastCGI

set -e  # Arrêter en cas d'erreur

echo "=== DÉMARRAGE DE LA CONFIGURATION WORDPRESS ==="

#-----------------------VÉRIFICATION DES VARIABLES D'ENVIRONNEMENT
echo "Vérification des variables d'environnement..."
required_vars="SQL_DATABASE SQL_USER SQL_PWD DOMAIN_NAME WP_TITLE WP_ADMIN_NAME WP_ADMIN_PWD WP_ADMIN_EMAIL WP_USER_NAME WP_USER_EMAIL WP_USER_PWD WP_USER_ROLE"

for var in $required_vars; do
    if [ -z "${!var}" ]; then
        echo "ERREUR: Variable d'environnement $var manquante"
        exit 1
    fi
done
echo "Variables d'environnement OK !"

# Fonction pour attendre MariaDB
wait_for_mariadb() {
    echo "Attente de MariaDB..."
    max_attempts=60
    attempt=0
    while ! nc -z mariadb 3306 && [ $attempt -lt $max_attempts ]; do
        attempt=$((attempt + 1))
        echo "Tentative $attempt/$max_attempts pour MariaDB..."
        sleep 2
    done
    if [ $attempt -eq $max_attempts ]; then
        echo "ERREUR: MariaDB non accessible après $max_attempts tentatives"
        exit 1
    fi
    echo "MariaDB est prêt !"
}

#-----------------------INSTALL WP-CLI (toujours) --> outil en ligne de commande
if [ ! -f /usr/bin/wp ]; then
    echo "Installation de WP-CLI..."
    curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
    chmod +x wp-cli.phar
    mv wp-cli.phar /usr/bin/wp
    echo "WP-CLI installé !"
fi


#-----------------------INSTALL WORDPRESS
if [ ! -f /var/www/wordpress/wp-config.php ]; then
    echo "=== INSTALLATION DE WORDPRESS ==="
    
    # Attendre que MariaDB soit prêt avant l'installation
    wait_for_mariadb
    
    # prepare wordpress directory
    mkdir -p /var/www/wordpress
    cd /var/www/wordpress
    chown -R www-data:www-data /var/www/wordpress
    
    # installer wordpress
    echo "Téléchargement de WordPress..."
    wp core download --allow-root
    
    if [ ! -f wp-config-sample.php ]; then
        echo "ERREUR: fichier wp-config-sample.php non trouvé..."
        exit 1
    fi
    
    echo "Configuration de WordPress..."
    cp wp-config-sample.php wp-config.php
    
    # Configuration de la base de données (remplacer par les var d'env)
    sed -i "s/database_name_here/$SQL_DATABASE/" wp-config.php
    sed -i "s/username_here/$SQL_USER/" wp-config.php
    sed -i "s/password_here/$SQL_PWD/" wp-config.php
    sed -i "s/localhost/mariadb/" wp-config.php
    
    # Ajouter les clés de sécurité WordPress
    wp config shuffle-salts --allow-root
    
    echo "Installation de WordPress..."
    # wordpress installation + configuration
    wp core install \
        --url="$DOMAIN_NAME" \
        --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN_NAME" \
        --admin_password="$WP_ADMIN_PWD" \
        --admin_email="$WP_ADMIN_EMAIL" \
        --allow-root
    
    # create a new user
    echo "Création de l'utilisateur WordPress..."
    wp user create "$WP_USER_NAME" "$WP_USER_EMAIL" \
        --user_pass="$WP_USER_PWD" \
        --role="$WP_USER_ROLE" \
        --allow-root
    
    echo "WordPress installé avec succès !"
else
    echo "=== WORDPRESS DÉJÀ INSTALLÉ ==="
    cd /var/www/wordpress
    
    if [ ! -f /usr/bin/wp ]; then
        echo "Installation de WP-CLI manquante..."
        curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
        chmod +x wp-cli.phar
        mv wp-cli.phar /usr/bin/wp
    fi
    
    # AJOUTER LA CONFIGURATION FS_METHOD même si WordPress existe déjà
    # Filesystem Method
    # pour ecrire directement sur le systeme de fichier
    # valeurs par defaut des permissions pour creer les fichiers/dossiers sur le disque
    if ! grep -q "FS_METHOD" wp-config.php; then
        echo "Ajout de la configuration FS_METHOD..."
        
        insert_text="// Désactiver demande FTP pour installer les plugins\\
define('FS_METHOD', 'direct');\\
\\
// Permissions des fichiers\\
define('FS_CHMOD_DIR', (0755 & ~ umask()));\\
define('FS_CHMOD_FILE', (0644 & ~ umask()));"
        
        sed -i "/\/\* That's all, stop editing/i$insert_text" wp-config.php
    fi
fi

#-----------------------PERMISSIONS
echo "Configuration des permissions..."
chown -R www-data:www-data /var/www/wordpress
find /var/www/wordpress -type d -exec chmod 755 {} \; # dossiers executables/entrables
find /var/www/wordpress -type f -exec chmod 644 {} \; # fichiers lectures pour tous, ecriture pour proprietaire
chmod 600 /var/www/wordpress/wp-config.php # lecture/ecriture

#-----------------------PHP-FPM CONFIGURATION
# Fast CGI Process Manager
echo "Configuration de PHP-FPM 8.2..."

# Vérifier que le fichier de configuration existe
if [ ! -f /etc/php/8.2/fpm/pool.d/www.conf ]; then
    echo "ERREUR: Fichier de configuration PHP-FPM non trouvé!"
    echo "Fichiers disponibles:"
    find /etc/php -name "*.conf" 2>/dev/null || echo "Aucun fichier de configuration trouvé"
    exit 1
fi

# Configurer PHP-FPM 8.2 pour écouter sur le port 9000
sed -i 's@listen = /run/php/php8.2-fpm.sock@listen = 9000@' /etc/php/8.2/fpm/pool.d/www.conf
sed -i 's/;listen.owner = www-data/listen.owner = www-data/' /etc/php/8.2/fpm/pool.d/www.conf
sed -i 's/;listen.group = www-data/listen.group = www-data/' /etc/php/8.2/fpm/pool.d/www.conf
sed -i 's/;listen.mode = 0660/listen.mode = 0660/' /etc/php/8.2/fpm/pool.d/www.conf

# Configuration supplementaire pour PHP-FPM
sed -i 's/;catch_workers_output = yes/catch_workers_output = yes/' /etc/php/8.2/fpm/pool.d/www.conf
sed -i 's/;decorate_workers_output = no/decorate_workers_output = no/' /etc/php/8.2/fpm/pool.d/www.conf

# Créer le répertoire run/php si nécessaire
mkdir -p /run/php

# Tester la configuration PHP-FPM
echo "Test de la configuration PHP-FPM..."
php-fpm8.2 -t

if [ $? -eq 0 ]; then
    echo "Configuration PHP-FPM OK !"
else
    echo "ERREUR: Configuration PHP-FPM invalide!"
    exit 1
fi

# Afficher les informations de débogage
echo "=== INFORMATIONS DE DÉBOGAGE ==="
echo "Version PHP: $(php --version | head -n 1)"
echo "Configuration PHP-FPM: $(grep '^listen' /etc/php/8.2/fpm/pool.d/www.conf)"
echo "Utilisateur PHP-FPM: $(grep '^user' /etc/php/8.2/fpm/pool.d/www.conf || echo 'www-data par défaut')"
echo "Groupe PHP-FPM: $(grep '^group' /etc/php/8.2/fpm/pool.d/www.conf || echo 'www-data par défaut')"

#-----------------------LAUNCH PHP-FPM
echo "=== DÉMARRAGE DE PHP-FPM 8.2 ==="
exec php-fpm8.2 -F