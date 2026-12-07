*This activity has been created as part of the 42 curriculum by tolfiboyy.*

# Inception

## Description

Inception is a system administration project from the 42 curriculum.

The goal of the project is to build a small web infrastructure using **Docker Compose** inside a **Virtual Machine**.

Each service runs inside its own Docker container and is built from a custom Dockerfile based on Debian.

The infrastructure contains three main services:

- **NGINX**
  - Acts as the only entry point to the infrastructure.
  - Exposes port `443`.
  - Uses HTTPS with TLS 1.2 and TLS 1.3.
  - Forwards PHP requests to the WordPress container.

- **WordPress + PHP-FPM**
  - Contains the WordPress website.
  - Executes PHP using PHP-FPM.
  - Communicates with MariaDB through the Docker network.
  - Automatically installs and configures WordPress on first startup.

- **MariaDB**
  - Stores the WordPress database.
  - Creates the WordPress database and SQL user during initialization.
  - Stores its data persistently.

The containers communicate through a dedicated Docker bridge network.

The website is available at:

```text
https://tolfiboyy.42.fr
```

## Project Architecture

```text
                    HTTPS :443
                        |
                        v
                     NGINX
                        |
                 FastCGI :9000
                        |
                        v
              WordPress + PHP-FPM
                        |
                   MariaDB :3306
                        |
                        v
                     MariaDB
```

All three containers are connected to the same Docker network.

Only NGINX exposes a port to the host.

## Persistent Data

Two Docker named volumes are used.

### WordPress data

The WordPress files are mounted inside the WordPress and NGINX containers at:

```text
/var/www/html
```

The data is stored on the host under:

```text
/home/tolfiboyy/data/wordpress
```

### MariaDB data

The database files are mounted inside the MariaDB container at:

```text
/var/lib/mysql
```

The data is stored on the host under:

```text
/home/tolfiboyy/data/mariadb
```

This allows the website and database to survive container deletion and recreation.

## Docker Images

Each service is built from its own Dockerfile:

```text
srcs/requirements/nginx/Dockerfile
srcs/requirements/wordpress/Dockerfile
srcs/requirements/mariadb/Dockerfile
```

No ready-to-use NGINX, WordPress or MariaDB images are used.

The images are based on Debian and are explicitly tagged rather than using the prohibited `latest` tag.

## Project Structure

```text
inception/
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/
│   ├── db_password.txt
│   ├── db_root_password.txt
│   ├── wp_admin_password.txt
│   └── wp_user_password.txt
└── srcs/
    ├── .env
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/
        │   └── tools/
        ├── nginx/
        │   ├── Dockerfile
        │   └── conf/
        └── wordpress/
            ├── Dockerfile
            └── tools/
```

The `secrets/` directory contains confidential information and must not be committed to Git.

## Instructions

### Requirements

The project must run inside a Linux Virtual Machine with:

- Docker
- Docker Compose
- GNU Make

### Domain configuration

The following domain must resolve to the IP address of the Virtual Machine:

```text
tolfiboyy.42.fr
```

For local testing, it can be configured in `/etc/hosts`, for example:

```text
10.0.2.15 tolfiboyy.42.fr
```

The IP address must match the actual IP address of the Virtual Machine.

### Build and start

From the root of the repository:

```bash
make
```

The Makefile creates the persistent data directories if required, builds the Docker images and starts the infrastructure with Docker Compose.

The website can then be accessed at:

```text
https://tolfiboyy.42.fr
```

Because the TLS certificate is self-signed, the browser may display a certificate warning.

### Stop the infrastructure

```bash
make down
```

This stops and removes the containers while preserving persistent data.

### Complete cleanup

```bash
make fclean
```

This removes the Docker resources associated with the project and deletes the persistent project data.

This operation removes the WordPress website content, users, uploads and MariaDB database.

### Rebuild

```bash
make re
```

### Check container status

```bash
make status
```

The project also contains a test target used during development to simulate the unexpected death of the WordPress main process and verify Docker's restart policy.

## WordPress Users

The WordPress database contains two WordPress users:

- one administrator;
- one additional non-administrator user.

The administrator username does not contain `admin` or `administrator`.

WordPress users are stored in the MariaDB `wp_users` table.

They can also be inspected using WP-CLI:

```bash
docker exec -it wordpress sh
wp user list --allow-root
```

## Secrets and Environment Variables

Non-sensitive configuration is stored in:

```text
srcs/.env
```

Examples include:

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

Passwords are not stored directly in Dockerfiles or in the Compose configuration.

They are stored as secret files outside the Git repository.

Docker Compose makes them available inside containers under:

```text
/run/secrets/
```

For example:

```text
/run/secrets/db_password
/run/secrets/db_root_password
/run/secrets/wp_admin_password
/run/secrets/wp_user_password
```

Variables ending in `_FILE` contain the path to these secret files rather than the secret value itself.

The initialization scripts then read their content when required.

## Main Design Choices

### Virtual Machines vs Docker

A **Virtual Machine** virtualizes an entire computer.

It contains its own operating system and kernel and therefore uses more resources.

A **Docker container** isolates applications while sharing the Linux kernel of the host system.

In this project, Docker itself runs inside a Virtual Machine.

```text
Physical machine
      |
      v
Virtual Machine
      |
      v
Docker
      |
      +--- NGINX container
      +--- WordPress container
      +--- MariaDB container
```

Containers are lighter and faster to create than complete Virtual Machines.

### Secrets vs Environment Variables

Environment variables are useful for configuration such as:

```text
DOMAIN_NAME
MYSQL_DATABASE
MYSQL_USER
```

However, environment variables should not be used carelessly for confidential values.

Docker secrets allow passwords to be provided to a container as files.

For example:

```text
/run/secrets/db_password
```

The script reads the file only when it needs the password.

This avoids putting confidential values directly inside Dockerfiles or configuration files committed to Git.

### Docker Network vs Host Network

The project uses a dedicated Docker bridge network.

Services can communicate using their service names:

```text
wordpress -> mariadb:3306
nginx -> wordpress:9000
```

Docker provides internal name resolution between containers on the same network.

Using the Docker network also isolates internal services from the host.

The project does not use host networking.

Only NGINX publishes a port:

```text
443:443
```

MariaDB and WordPress remain accessible only through the internal Docker network.

### Docker Volumes vs Bind Mounts

A Docker named volume is referenced using a Docker-managed name:

```text
wordpress_data:/var/www/html
```

A direct bind mount would instead directly reference a host path:

```text
/home/user/data:/var/www/html
```

In this project, named Docker volumes are declared with the local driver and configured to persist their data under:

```text
/home/tolfiboyy/data
```

This provides named Docker storage while allowing the persistent files to be located in the required host directory.

## PID 1 and Container Processes

A container remains running as long as its main process, PID 1, is running.

The project therefore runs the real service processes in the foreground instead of using artificial commands such as:

```text
tail -f
sleep infinity
while true
```

Examples include:

```text
nginx -g "daemon off;"
php-fpm8.2 -F
exec mariadbd
```

Using `exec` in initialization scripts replaces the shell process with the actual service process.

Docker can therefore correctly supervise the service and restart the container if the process crashes.

## Service Startup

Docker Compose dependency declarations define the startup relationship between services.

However, starting a container does not necessarily mean that its service is ready.

For this reason, the WordPress initialization script actively waits for MariaDB to respond before attempting to configure WordPress.

## Resources

Useful resources used while learning and developing this project:

- Docker documentation — Dockerfiles, containers, networks, volumes and Compose
- Docker Compose documentation
- Debian documentation
- NGINX documentation
- OpenSSL documentation
- MariaDB documentation
- WordPress documentation
- WP-CLI documentation
- PHP-FPM documentation
- Linux manual pages

### Use of AI

AI was used as a learning and debugging aid during the project.

It was mainly used to:

- explain Docker images, containers and volumes;
- understand PID 1 and foreground processes;
- understand Docker networks and service communication;
- explain Docker secrets and environment variables;
- understand NGINX, FastCGI and PHP-FPM;
- explain MariaDB and basic SQL queries;
- help diagnose startup and permission issues;
- explain shell and Makefile syntax;
- design verification tests for persistence, TLS and restart policies;
- review the project requirements and documentation.

All generated suggestions were reviewed, tested and discussed before being integrated into the project.
