# syntax=docker/dockerfile:1
#
# Web tools (botroster, charbrowser, EQEmuAllakhazamClone, peqphpeditor, playtest):
# PHP 7.4 + Apache, the same PHP version and settings as the XAMPP install they ran on.
FROM php:7.4-apache

RUN apt-get update && apt-get install -y --no-install-recommends \
        libpng-dev libjpeg62-turbo-dev libfreetype6-dev libbz2-dev \
        gettext-base \
        perl libdbi-perl libdbd-mysql-perl \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" gd mysqli pdo_mysql exif gettext bz2 \
    && a2enmod rewrite headers speling \
    && rm -rf /var/lib/apt/lists/* \
    && php -m | grep -qx sodium

COPY docker/web/php.ini /usr/local/etc/php/conf.d/zz-eqemu.ini
COPY docker/web/apache.conf /etc/apache2/conf-enabled/eqemu.conf
COPY docker/templates/eqemu_config.json.tmpl /opt/eqemu-docker/eqemu_config.json.tmpl
COPY --chmod=0755 docker/web/entrypoint.sh /opt/eqemu-docker/web-entrypoint.sh

ENTRYPOINT ["/opt/eqemu-docker/web-entrypoint.sh"]
CMD ["apache2-foreground"]
