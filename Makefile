WP_DATA = /home/cmaubert/data/wordpress
DB_DATA = /home/cmaubert/data/mariadb
srcs = ./srcs/docker-compose.yml

all:up

up: build
			@mkdir -p $(WP_DATA)
			@mkdir -p $(DB_DATA)
			# -p imbricate directories
			@echo "Construction and launch of the infrastructure..."
			docker compose -f $(srcs) up -d
			# -f configuration file path
			# -d background

down:
			docker compose -f $(srcs) down

stop:
			docker compose -f $(srcs) stop

start:
			docker compose -f $(srcs) start

build:
			docker compose -f $(srcs) build

clean:
			@echo "Stopping and deleting containers and networks"
			docker compose -f $(srcs) down --rmi all -v

fclean: clean
			@echo "Cleaning of the datas and volumes..."
			@sudo rm -rf $(WP_DATA) 2>/dev/null || true
			@sudo rm -rf $(DB_DATA) 2>/dev/null || true
			@echo "Cleaning finished"

re: clean up

prune: fclean
			@echo "Cleaning the system Docker..."
			@docker system prune -a --volumes -f

status:
			docker compose -f $(srcs) ps

.PHONY: all up down clean fclean re prune status