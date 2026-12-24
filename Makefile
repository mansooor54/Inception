NAME		= inception
COMPOSE		= docker compose -f srcs/docker-compose.yml
DATA_PATH	?= /home/malmarzo/data
VOL_DIRS	= $(DATA_PATH)/mariadb $(DATA_PATH)/wordpress $(DATA_PATH)/portainer

.PHONY: all up build down start stop restart ps logs setup dirs clean fclean re

all: up

setup:
	@chmod +x srcs/requirements/tools/setup_secrets.sh
	@./srcs/requirements/tools/setup_secrets.sh

dirs:
	@mkdir -p $(VOL_DIRS)

up: setup dirs
	$(COMPOSE) up -d --build

build: setup dirs
	$(COMPOSE) build

down:
	$(COMPOSE) down

start:
	$(COMPOSE) start

stop:
	$(COMPOSE) stop

restart: down up

ps:
	$(COMPOSE) ps

logs:
	$(COMPOSE) logs -f

clean:
	$(COMPOSE) down --volumes --rmi local

fclean:
	$(COMPOSE) down --volumes --rmi all --remove-orphans
	@if [ "$$(id -u)" -eq 0 ]; then rm -rf $(VOL_DIRS); else sudo rm -rf $(VOL_DIRS); fi
	docker system prune -af --volumes

re: fclean all
