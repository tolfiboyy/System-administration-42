FROM debian:bookworm

RUN apt-get update \
    && apt-get install -y \
       php-fpm \
       php-mysql \
       php-gd \
       curl \
       ca-certificates \
       mariadb-client \
    && rm -rf /var/lib/apt/lists/*

RUN sed -i 's|listen = /run/php/php8.2-fpm.sock|listen = 9000|' \
    /etc/php/8.2/fpm/pool.d/www.conf

RUN curl -o /usr/local/bin/wp \
         https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x /usr/local/bin/wp

COPY tools/init_wordpress.sh /usr/local/bin/init_wordpress.sh

ENTRYPOINT ["/usr/local/bin/init_wordpress.sh"] 
