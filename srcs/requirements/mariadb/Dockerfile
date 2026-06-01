
# base image
FROM debian:bookworm-slim

# for the installation -> default response
ENV DEBIAN_FRONTEND=noninteractive

# update and upgrade the system
RUN apt-get update && apt-get install -y --no-install-recommends \
    mariadb-server \
    mariadb-client \
    && rm -rf /var/lib/apt/lists/*

# necessary directories and permission
RUN mkdir -p /var/run/mysqld /var/log/mysql \ 
    && chown -R mysql:mysql /var/run/mysqld /var/lib/mysql /var/log/mysql \
    && chmod 755 /var/run/mysqld /var/log/mysql

# -R all files and directories (recursive)
# owner = mysql:mysql (utilisateur:goupe)
# puis chemin
# /var/run/mysqld → où MySQL stocke son socket
# /var/lib/mysql → où il stocke les bases de données
# /var/log/mysql → où il écrit ses logs

# copy MDB config (verif chemin)
COPY ./mdb-conf.sh /mdb-conf.sh
COPY ./conf/my.cnf /etc/mysql/mariadb.conf.d/my.cnf
RUN chmod +x /mdb-conf.sh

# expose port
EXPOSE 3306

# entrypoint = programme execute automatiquement quand le conteneur demarre
ENTRYPOINT ["./mdb-conf.sh"]