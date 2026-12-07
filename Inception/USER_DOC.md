# Inception User Documentation

## Overview

This project provides a WordPress website running inside a Docker-based infrastructure.

The stack contains three services:

- **NGINX** — HTTPS web server and only external entry point.
- **WordPress + PHP-FPM** — website and PHP application.
- **MariaDB** — database used by WordPress.

The website is available through HTTPS at:

```text
https://tolfiboyy.42.fr
```

Only port `443` is exposed to the host.

## Starting the Infrastructure

From the root of the project:

```bash
make
```

This command creates the required persistent data directories if necessary, builds the Docker images, creates the Docker network and volumes, and starts the containers.

Check the running containers with:

```bash
docker ps
```

or:

```bash
make status
```

The expected containers are:

```text
nginx
wordpress
mariadb
```

## Stopping the Infrastructure

To stop and remove the containers while preserving persistent data:

```bash
make down
```

Starting the project again with:

```bash
make
```

should restore the same WordPress website and database contents.

## Rebuilding the Infrastructure

To completely recreate the project:

```bash
make re
```

Be aware that the project's `fclean` target removes persistent project data.

## Accessing the Website

Open a browser and visit:

```text
https://tolfiboyy.42.fr
```

NGINX uses a self-signed TLS certificate.

The browser may therefore display a certificate warning even though the connection is encrypted.

## Accessing WordPress Administration

The WordPress administration panel is available at:

```text
https://tolfiboyy.42.fr/wp-admin
```

Use the configured WordPress administrator credentials.

The administrator account is created automatically during the initial WordPress installation.

A second WordPress user is also created automatically.

## Credentials

Passwords are stored locally in the project's:

```text
secrets/
```

directory.

Examples include:

```text
secrets/db_password.txt
secrets/db_root_password.txt
secrets/wp_admin_password.txt
secrets/wp_user_password.txt
```

These files contain sensitive information and must not be committed to Git.

Non-sensitive configuration is stored in:

```text
srcs/.env
```

The `.env` file contains values such as:

```text
DOMAIN_NAME
MYSQL_DATABASE
MYSQL_USER
WP_TITLE
WP_ADMIN_USER
WP_ADMIN_EMAIL
WP_USER
WP_USER_EMAIL
```

## Checking Service Status

### Show containers

```bash
docker ps
```

To include stopped containers:

```bash
docker ps -a
```

### Show logs

All stack logs:

```bash
docker compose -f srcs/docker-compose.yml logs
```

A specific service:

```bash
docker compose -f srcs/docker-compose.yml logs nginx
```

```bash
docker compose -f srcs/docker-compose.yml logs wordpress
```

```bash
docker compose -f srcs/docker-compose.yml logs mariadb
```

Follow logs in real time:

```bash
docker compose -f srcs/docker-compose.yml logs -f
```

## Checking the Docker Network

List Docker networks:

```bash
docker network ls
```

Inspect the project network:

```bash
docker network inspect srcs_inception
```

The network should contain:

```text
nginx
wordpress
mariadb
```

The exact network name may depend on the Docker Compose project name.

## Checking Volumes

List volumes:

```bash
docker volume ls
```

The project uses two persistent named volumes:

```text
srcs_mariadb_data
srcs_wordpress_data
```

Inspect them with:

```bash
docker volume inspect srcs_mariadb_data
```

```bash
docker volume inspect srcs_wordpress_data
```

Persistent data is stored on the host under:

```text
/home/tolfiboyy/data/mariadb
/home/tolfiboyy/data/wordpress
```

## Checking WordPress Users

Enter the WordPress container:

```bash
docker exec -it wordpress sh
```

Then:

```bash
wp user list --allow-root
```

Alternatively, users can be checked directly from the database.

Enter MariaDB:

```bash
docker exec -it mariadb mariadb -u wp_user -p
```

Then:

```sql
USE wordpress;
```

```sql
SELECT ID, user_login, user_email FROM wp_users;
```

The database must contain two WordPress users.

## Basic MariaDB Commands

Show databases:

```sql
SHOW DATABASES;
```

Select the WordPress database:

```sql
USE wordpress;
```

Show tables:

```sql
SHOW TABLES;
```

Show WordPress users:

```sql
SELECT ID, user_login, user_email FROM wp_users;
```

Show WordPress posts:

```sql
SELECT ID, post_title, post_status
FROM wp_posts
WHERE post_type = 'post';
```

Leave MariaDB:

```sql
exit;
```

## Checking HTTPS

Test the website from the command line:

```bash
curl -k -I https://tolfiboyy.42.fr
```

A valid HTTP response means NGINX is responding over HTTPS.

## Checking TLS

Test TLS 1.2:

```bash
openssl s_client -connect tolfiboyy.42.fr:443 -tls1_2
```

Test TLS 1.3:

```bash
openssl s_client -connect tolfiboyy.42.fr:443 -tls1_3
```

Both protocols should successfully establish a connection.

NGINX is configured to accept only TLS 1.2 and TLS 1.3.

## Restart Policy

The containers use Docker restart policies.

The current policy can be inspected with:

```bash
docker inspect wordpress --format='{{.HostConfig.RestartPolicy.Name}}'
```

The expected result is:

```text
always
```

The same command can be used for NGINX and MariaDB.

## Data Persistence

WordPress database content such as users, posts, pages, settings and metadata is stored in MariaDB.

Uploaded files such as images are stored in the WordPress filesystem under:

```text
wp-content/uploads
```

Because both services use persistent volumes, deleting and recreating the containers does not normally delete this data.

## Complete Data Removal

The project's `fclean` Makefile target performs a destructive cleanup.

It removes Docker resources and clears the persistent directories.

This means that WordPress posts, users, uploaded files and the MariaDB database will be deleted.

Do not run it if the existing project data must be preserved.
