# Medplum Backend Setup

Self-hosted Medplum FHIR backend using Docker Compose.

## Quick Start

1. **Start the services:**
   ```bash
   docker-compose up -d
   ```

2. **View logs:**
   ```bash
   docker-compose logs -f
   ```

3. **Verify services are running:**
   ```bash
   docker-compose ps
   ```

4. **Test the API:**
   ```bash
   curl http://localhost:8103/healthcheck
   ```

## Default Credentials

- **Admin Login:** `admin@example.com` / `medplum`
- **Database:** `medplum` / `medplum_secure_password_change_this`
- **Redis Password:** `redis_secure_password_change_this`

⚠️ **Change these passwords before production use!**

## Services

- **Medplum Server:** http://localhost:8103
- **PostgreSQL:** localhost:5432
- **Redis:** localhost:6379

## Useful Commands

```bash
# Stop services
docker-compose stop

# Restart services
docker-compose restart

# View logs for specific service
docker-compose logs -f medplum-server

# Destroy everything (including data)
docker-compose down -v

# Check resource usage
docker stats
```

## Next Steps

Refer to [instruction.md](instruction.md) for detailed configuration, production setup, and troubleshooting.
