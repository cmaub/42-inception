FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    ca-certificates \
    mariadb-client \
    netcat-openbsd \
    php8.2-fpm \
    php8.2-mysql \
    php8.2-curl \
    php8.2-gd \
    php8.2-xml \
    php8.2-mbstring \
    php8.2-zip \
    php8.2-intl \
    && rm -rf /var/lib/apt/lists/*

    # netcat-openbsd : check if the db is accessible for execute the command of the configuration script
    # php extensions (import/exprot, strings, ...)

    COPY ./wp_conf.sh /

    RUN chmod +x wp_conf.sh

    ENTRYPOINT ["./wp_conf.sh"]
