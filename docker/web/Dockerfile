# syntax=docker/dockerfile:1
#
# Web tools (botroster, charbrowser, EQEmuAllakhazamClone, peqphpeditor, playtest):
# PHP 8.4 + Apache (security fixes until the end of 2028).
# The same image runs web-init, which clones the tools and writes their configs, so a
# first `docker compose up -d` needs nothing else.
FROM php:8.4-apache

RUN apt-get update && apt-get install -y --no-install-recommends \
        libpng-dev libjpeg62-turbo-dev libfreetype6-dev libbz2-dev \
        gettext-base git ca-certificates \
        perl libdbi-perl libdbd-mysql-perl \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" gd mysqli pdo_mysql exif gettext bz2 \
    && a2enmod rewrite headers speling substitute proxy proxy_http proxy_wstunnel \
    && rm -rf /var/lib/apt/lists/* \
    && git config --system --add safe.directory '*' \
    && php -m | grep -qx sodium

COPY docker/web/php.ini /usr/local/etc/php/conf.d/zz-eqemu.ini
COPY docker/web/apache.conf /etc/apache2/conf-enabled/eqemu.conf
COPY docker/templates/eqemu_config.json.tmpl /opt/eqemu-docker/eqemu_config.json.tmpl
COPY docker/web/ /opt/eqemu-docker/web/
COPY --chmod=0755 docker/git-sync.sh docker/web-init.sh /opt/eqemu-docker/
COPY --chmod=0755 docker/web/entrypoint.sh /opt/eqemu-docker/web-entrypoint.sh

ENTRYPOINT ["/opt/eqemu-docker/web-entrypoint.sh"]
CMD ["apache2-foreground"]
