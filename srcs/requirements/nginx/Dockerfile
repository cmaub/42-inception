FROM debian:bookworm-slim

# install software
RUN apt update && apt install -y --no-install-recommends \
    procps \
    nginx \
    openssl \
    curl \
    && rm -rf /var/lib/apt/lists/*

# docker exec -it nginx bash / ps aux

# ssl certificate
# req certificate signing request
# -x509 self-signed certificate
# nodes no DES key read automatically at startup without manual intervention
RUN mkdir -p /etc/nginx/ssl \ 
    && openssl req -x509 -nodes \
    -out /etc/nginx/ssl/certificate.crt \
    -keyout /etc/nginx/ssl/private_key.key \
    -subj "/C=FR/ST=IDF/L=Paris/O=42/OU=42/CN=cmaubert.42.fr" 

# copy nginx config
# /var/run/nginx --> PID/socket
RUN mkdir -p /var/run/nginx
COPY conf/nginx.conf /etc/nginx/nginx.conf

# repertory for static files
# authorise www-data (nginx user)
RUN mkdir -p /var/www/wordpress
RUN chown -R www-data:www-data /var/www/wordpress

# launch nginx as pid 1
CMD ["nginx", "-g", "daemon off;"]