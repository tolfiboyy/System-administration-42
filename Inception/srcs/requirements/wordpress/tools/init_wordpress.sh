#!/bin/sh

set -eu

MYSQL_PASSWORD="$(cat "$MYSQL_PASSWORD_FILE")"
WP_ADMIN_PASSWORD="$(cat "$WP_ADMIN_PASSWORD_FILE")"
WP_USER_PASSWORD="$(cat "$WP_USER_PASSWORD_FILE")"

mkdir -p /var/www/html
cd /var/www/html

echo "Waiting for MariaDB..."

until mariadb-admin ping \
	-h mariadb \
	-u "$MYSQL_USER" \
	-p"$MYSQL_PASSWORD" \
	--silent
do
	sleep 1
done

if [ ! -f wp-load.php ]; then
	wp core download --allow-root
fi

if [ ! -f wp-config.php ]; then
   wp config create \
	--dbname="$MYSQL_DATABASE" \
	--dbuser="$MYSQL_USER" \
	--dbpass="$MYSQL_PASSWORD" \
	--dbhost="mariadb:3306" \
	--allow-root
fi

if ! wp core is-installed --allow-root; then
        wp core install \
	--url="https://${DOMAIN_NAME}" \
	--title="$WP_TITLE" \
	--admin_user="$WP_ADMIN_USER" \
	--admin_password="$WP_ADMIN_PASSWORD" \
	--admin_email="$WP_ADMIN_EMAIL" \
	--skip-email \
	--allow-root
fi

if ! wp user get "$WP_USER" --allow-root > /dev/null 2>&1; then
	wp user create "$WP_USER" "$WP_USER_EMAIL" \
		--user_pass="$WP_USER_PASSWORD" \
		--role=author \
		--allow-root
fi

chown -R www-data:www-data /var/www/html

exec php-fpm8.2 -F
