#!/bin/sh

set -eu

mkdir -p /run/mysqld
chown -R mysql:mysql /run/mysqld /var/lib/mysql

if [ ! -d "/var/lib/mysql/mysql" ]; then
	echo "Initialization of MariadB..."

	mariadb-install-db \
		--user=mysql \
		--datadir=/var/lib/mysql
	
	MYSQL_PASSWORD=$(cat "$MYSQL_PASSWORD_FILE")
	MYSQL_ROOT_PASSWORD=$(cat "$MYSQL_ROOT_PASSWORD_FILE")

	mariadbd \
		--user=mysql \
		--datadir=/var/lib/mysql \
		--skip-networking &

	TEMP_PID=$!

	until mariadb-admin ping --silent; do
		echo "wait..."
		sleep 1
	done

echo "MYSQL_DATABASE=$MYSQL_DATABASE"
echo "MYSQl_USER=$MYSQL_USER"
echo "Creating the base and the SQL user..."

mariadb -u root <<EOF
DELETE FROM mysql.user WHERE User = '';

CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE};

CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%'
IDENTIFIED BY '${MYSQL_PASSWORD}';

GRANT ALL PRIVILEGES
ON ${MYSQL_DATABASE}.*
TO '${MYSQL_USER}'@'%';

ALTER USER 'root'@'localhost'
IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';

FLUSH PRIVILEGES;
EOF

	mariadb-admin \
		-u root \
		-p"${MYSQL_ROOT_PASSWORD}" \
		shutdown

	wait "$TEMP_PID"

	unset MYSQL_PASSWORD
	unset MYSQL_ROOT_PASSWORD
fi

echo "Final launch of MariaDB..."

exec mariadbd \
	--user=mysql \
	--datadir=/var/lib/mysql
