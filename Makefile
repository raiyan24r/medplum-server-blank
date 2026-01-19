.PHONY: up down logs logs-tail logs-db db

up:
	docker-compose up -d

down:
	docker-compose down

logs:
	docker-compose logs -f

logs-tail:
	docker-compose logs --tail=100

logs-db:
	docker-compose logs -f postgres

db:
	docker exec -it medplum-postgres psql -U medplum -d medplum
