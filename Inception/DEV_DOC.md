# Inception Developer Documentation

## Overview

This document describes how to set up, build, run and maintain the Inception infrastructure.

The project contains three Docker services:

```text
nginx
wordpress
mariadb
```

Each service is built from a custom Dockerfile.

Docker Compose manages container creation, service dependencies, networking, secrets, persistent volumes and restart policies.

## Prerequisites

The project must be executed inside a Linux Virtual Machine.

The environment requires:

```text
Docker
Docker Compose
GNU Make
```

Verify Docker:

```bash
docker --version
```

Verify Docker Compose:

```bash
docker compose version
```

Verify Make:

```bash
make --version
```

## Repository Structure

```text
inception/
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/
└── srcs/
    ├── .env
    ├── docker-compose.yml
    └── requirements/
        ├── nginx/
        ├── wordpress/
        └── mariadb/
```

Each service directory contains its Dockerfile and required configuration/scripts.

## Environment Configuration

The main non-sensitive configuration is stored in:

```text
srcs/.env
```

It contains configuration such as:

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

For this project, the domain is:

```text
tolfiboyy.42.fr
```

The domain must resolve to the local Virtual Machine IP address.

This can be configured using `/etc/hosts`.

Example:

```text
10.0.2.15 tolfiboyy.42.fr
```

Replace the IP address with the actual VM address if necessary.

## Secrets

Sensitive values are stored as local files under:

```text
secrets/
```

The project uses secrets for values such as:

```text
db_password
db_root_password
wp_admin_password
wp_user_password
```

Docker Compose declares the source files globally.

A service then explicitly declares which secrets it needs.

Inside a container, secrets are mounted under:

```text
/run/secrets/
```

For example:

```text
/run/secrets/db_password
```

The initialization scripts receive variables such as:

```text
MYSQL_PASSWORD_FILE=/run/secrets/db_password
```

The script can then load the real value:

```sh
MYSQL_PASSWORD="$(cat "$MYSQL_PASSWORD_FILE")"
```

This keeps the actual password outside the Dockerfile and normal environment configuration.

The `secrets/` directory must remain ignored by Git.

## Building the Project

The project is built using the root Makefile.

From the repository root:

```bash
make
```

The Makefile creates `/home/tolfiboyy/data/mariadb` and `/home/tolfiboyy/data/wordpress`, invokes Docker Compose, builds the custom Docker images and launches the stack.

The Compose file is located at:

```text
srcs/docker-compose.yml
```

## Makefile Targets

### Build and launch

```bash
make
```

### Stop containers

```bash
make down
```

### Show status

```bash
make status
```

### Complete cleanup

```bash
make fclean
```

The `fclean` target is destructive because it removes the persistent project data.

### Rebuild

```bash
make re
```

### Restart policy test

A development target can intentionally kill the WordPress main process from the host in order to test:

```text
restart: always
```

The host PID of the WordPress container can be obtained with:

```bash
docker inspect wordpress --format='{{.State.Pid}}'
```

Killing that host PID simulates an unexpected service crash rather than a normal Docker stop.

## Docker Compose

The Compose configuration defines three services:

```text
mariadb
wordpress
nginx
```

### Startup relationship

```text
MariaDB
   |
   v
WordPress
   |
   v
NGINX
```

`depends_on` controls container startup ordering.

It does not guarantee that the dependent service is already ready.

For this reason, the WordPress initialization script actively waits until MariaDB answers before continuing.

## Docker Network

The project uses a dedicated bridge network.

All three containers join that network.

This allows Docker DNS to resolve service names automatically.

WordPress can therefore reach MariaDB using:

```text
mariadb:3306
```

NGINX can reach PHP-FPM using:

```text
wordpress:9000
```

No host networking or Docker links are required.

Only NGINX publishes a host port.

## NGINX

NGINX is the only public entry point.

Port mapping:

```text
443:443
```

NGINX listens using HTTPS.

The configuration allows:

```text
TLSv1.2
TLSv1.3
```

The certificate and private key are generated during the NGINX image build.

NGINX serves the WordPress filesystem from:

```text
/var/www/html
```

PHP requests are matched and forwarded using FastCGI to:

```text
wordpress:9000
```

NGINX stays in the foreground using:

```text
nginx -g 'daemon off;'
```

This allows NGINX to remain the container's main process.

## WordPress

The WordPress container contains WordPress, PHP, PHP-FPM, WP-CLI and MariaDB client tools required for readiness checks.

The initialization script:

1. reads the required Docker secrets;
2. creates `/var/www/html` if required;
3. waits for MariaDB;
4. downloads WordPress if absent;
5. creates `wp-config.php` if absent;
6. installs WordPress if not already installed;
7. creates the required second WordPress user if absent;
8. configures filesystem ownership;
9. starts PHP-FPM in the foreground.

PHP-FPM runs using:

```text
php-fpm8.2 -F
```

The `-F` option keeps PHP-FPM in the foreground.

The script uses `exec` when starting the final service so that PHP-FPM becomes PID 1.

## WordPress User Creation

The first administrator is created during:

```text
wp core install
```

A second user is created using WP-CLI.

Before creation, the script verifies whether the user already exists.

This makes the initialization logic idempotent: restarting the container does not create duplicate users.

WordPress users can be checked with:

```bash
docker exec -it wordpress sh
```

then:

```bash
wp user list --allow-root
```

## MariaDB

The MariaDB initialization script:

1. prepares MariaDB runtime directories;
2. initializes the database files when no existing database is found;
3. starts a temporary MariaDB instance;
4. waits until it is ready;
5. creates the WordPress database;
6. creates the SQL user;
7. grants database permissions;
8. configures the MariaDB root password;
9. stops the temporary server;
10. starts the real MariaDB service.

The final MariaDB process is launched using `exec`, allowing it to become PID 1.

MariaDB listens internally on:

```text
3306
```

It does not publish port 3306 to the host.

## PID 1

Docker containers remain alive while their PID 1 process remains alive.

The containers therefore run their real services directly in the foreground.

The project does not rely on artificial keep-alive commands such as:

```text
tail -f
sleep infinity
while true
```

Examples of real foreground processes used by the project are:

```text
mariadbd
php-fpm8.2 -F
nginx -g 'daemon off;'
```

This also allows Docker restart policies to detect actual service crashes.

## Restart Policy

Each service uses:

```yaml
restart: always
```

The policy can be inspected with:

```bash
docker inspect nginx --format='{{.HostConfig.RestartPolicy.Name}}'
```

```bash
docker inspect wordpress --format='{{.HostConfig.RestartPolicy.Name}}'
```

```bash
docker inspect mariadb --format='{{.HostConfig.RestartPolicy.Name}}'
```

## Persistent Volumes

Two Docker named volumes are used.

### MariaDB

Container path:

```text
/var/lib/mysql
```

Host data directory:

```text
/home/tolfiboyy/data/mariadb
```

### WordPress

Container path:

```text
/var/www/html
```

Host data directory:

```text
/home/tolfiboyy/data/wordpress
```

NGINX also mounts the WordPress volume so it can access the website files.

## Inspecting Volumes

List volumes:

```bash
docker volume ls
```

Inspect MariaDB:

```bash
docker volume inspect srcs_mariadb_data
```

Inspect WordPress:

```bash
docker volume inspect srcs_wordpress_data
```

The exact prefix may vary depending on the Compose project name.

## Persistence Behavior

Containers and volumes are separate Docker concepts.

Removing a container does not inherently delete persistent volume data.

For this project:

```text
WordPress posts/users/settings
        |
        v
MariaDB database
        |
        v
/home/tolfiboyy/data/mariadb
```

while:

```text
WordPress core/files/uploads
        |
        v
wordpress_data
        |
        v
/home/tolfiboyy/data/wordpress
```

WordPress uploads are physically stored in the WordPress volume, while information describing those attachments is also stored in MariaDB.

## Useful Docker Commands

List running containers:

```bash
docker ps
```

List all containers:

```bash
docker ps -a
```

List images:

```bash
docker images
```

List networks:

```bash
docker network ls
```

List volumes:

```bash
docker volume ls
```

Inspect a container:

```bash
docker inspect wordpress
```

Open a shell inside a container:

```bash
docker exec -it wordpress sh
```

View logs:

```bash
docker compose -f srcs/docker-compose.yml logs
```

Follow logs:

```bash
docker compose -f srcs/docker-compose.yml logs -f
```

## Useful WP-CLI Commands

Enter the WordPress container:

```bash
docker exec -it wordpress sh
```

List users:

```bash
wp user list --allow-root
```

Get a user:

```bash
wp user get USERNAME --allow-root
```

Check WordPress installation:

```bash
wp core is-installed --allow-root
```

When WP-CLI help attempts to use the unavailable `less` pager:

```bash
PAGER=cat wp help user --allow-root
```

## Useful MariaDB Commands

Open a MariaDB shell:

```bash
docker exec -it mariadb mariadb -u wp_user -p
```

Show databases:

```sql
SHOW DATABASES;
```

Select WordPress:

```sql
USE wordpress;
```

Show tables:

```sql
SHOW TABLES;
```

List WordPress users:

```sql
SELECT ID, user_login, user_email
FROM wp_users;
```

List WordPress posts:

```sql
SELECT ID, post_title
FROM wp_posts
WHERE post_type = 'post';
```

## TLS Verification

TLS 1.2:

```bash
openssl s_client -connect tolfiboyy.42.fr:443 -tls1_2
```

TLS 1.3:

```bash
openssl s_client -connect tolfiboyy.42.fr:443 -tls1_3
```

Both should successfully negotiate a TLS connection.

## Development Verification

Before submission, verify:

- all three containers are running;
- only NGINX exposes port 443;
- the dedicated Docker network contains all services;
- both named volumes exist;
- persistent data exists under `/home/tolfiboyy/data`;
- the website is reachable at `https://tolfiboyy.42.fr`;
- TLS 1.2 works;
- TLS 1.3 works;
- both WordPress users exist;
- no image uses the `latest` tag;
- no password is hardcoded in Dockerfiles;
- secrets are not committed to Git;
- no prohibited infinite keep-alive loop is used;
- container restart policies are active.
