all:
	mkdir -p /home/tolfiboyy/data/mariadb
	mkdir -p /home/tolfiboyy/data/wordpress
	docker compose -f srcs/docker-compose.yml up -d --build

down:
	docker compose -f srcs/docker-compose.yml down

clean:
	docker compose -f srcs/docker-compose.yml down

fclean:
	docker compose -f srcs/docker-compose.yml down -v
	rm -rf /home/tolfiboyy/data/mariadb/*
	rm -rf /home/tolfiboyy/data/wordpress/*

status:
	docker ps -a

death:
	$(MAKE) status
	@VALUE=$$(docker inspect wordpress --format='{{.State.Pid}}'); \
	echo "Killing wordpress PID: $$VALUE"; \
	sudo kill -9 $$VALUE
	@echo "waiting for wordpress to restart...";
	@sleep 5
	echo "Wordpress back at it again !"
	$(MAKE) status

volume:
	@printf "/----------------------------/\n"
	@docker volume ls
	@printf "/----------------------------/\n"

re: fclean all

.PHONY: all down clean fclean re
