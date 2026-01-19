# Self-Hosting Medplum Backend with Docker Compose

This guide explains how to use the official Docker image (`medplum/medplum-server:latest`) with Docker Compose to self-host the complete Medplum FHIR backend. The Docker image comes pre-configured with everything you need.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Docker Compose Setup](#docker-compose-setup)
3. [Environment Variables](#environment-variables)
4. [Starting the Services](#starting-the-services)
5. [Verification](#verification)
6. [Accessing the Backend](#accessing-the-backend)
7. [Production Configuration](#production-configuration)
8. [Troubleshooting](#troubleshooting)

---

## Prerequisites

- **Docker** (version 20.10+)
- **Docker Compose** (version 2.0+)
- **Domain name** (for production deployments)
- **SSL Certificate** (for production HTTPS)

**Check installations:**

```bash
docker --version
docker-compose --version
```

---

## Docker Compose Setup

### Create `docker-compose.yml`

The official Medplum Docker image handles all the backend logic. You just need to provide PostgreSQL and Redis:

```yaml
version: '3.8'

services:
  # PostgreSQL Database
  postgres:
    image: postgres:16-alpine
    restart: always
    container_name: medplum-postgres
    environment:
      POSTGRES_USER: medplum
      POSTGRES_PASSWORD: medplum_secure_password_change_this
      POSTGRES_DB: medplum
    ports:
      - '5432:5432'
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ['CMD-SHELL', 'pg_isready -U medplum']
      interval: 10s
      timeout: 5s
      retries: 5

  # Redis Cache
  redis:
    image: redis:7-alpine
    restart: always
    container_name: medplum-redis
    command: redis-server --requirepass redis_secure_password_change_this
    ports:
      - '6379:6379'
    volumes:
      - redis_data:/data
    healthcheck:
      test: ['CMD', 'redis-cli', '-a', 'redis_secure_password_change_this', 'ping']
      interval: 10s
      timeout: 5s
      retries: 5

  # Official Medplum Server
  medplum-server:
    image: medplum/medplum-server:latest
    restart: always
    container_name: medplum-server
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy
    ports:
      - '8103:8103'
    environment:
      # Server Configuration
      MEDPLUM_PORT: '8103'
      MEDPLUM_BASE_URL: 'http://localhost:8103/'
      MEDPLUM_APP_BASE_URL: 'http://localhost:3000/'

      # Database Configuration
      MEDPLUM_DATABASE_HOST: 'postgres'
      MEDPLUM_DATABASE_PORT: '5432'
      MEDPLUM_DATABASE_DBNAME: 'medplum'
      MEDPLUM_DATABASE_USERNAME: 'medplum'
      MEDPLUM_DATABASE_PASSWORD: 'medplum_secure_password_change_this'

      # Redis Configuration
      MEDPLUM_REDIS_HOST: 'redis'
      MEDPLUM_REDIS_PORT: '6379'
      MEDPLUM_REDIS_PASSWORD: 'redis_secure_password_change_this'

      # Storage Configuration
      MEDPLUM_STORAGE_BASE_URL: 'http://localhost:8103/storage/'
      MEDPLUM_BINARY_STORAGE: 'file:./binary/'

      # CORS and API Settings
      MEDPLUM_ALLOWED_ORIGINS: '*'
      MEDPLUM_INTROSPECTION_ENABLED: 'true'

    volumes:
      - medplum_binary:/app/binary
    healthcheck:
      test:
        [
          'CMD',
          'node',
          '-e',
          'fetch("http://localhost:8103/healthcheck").then(r => r.json()).then(() => process.exit(0)).catch(() => process.exit(1))',
        ]
      interval: 30s
      timeout: 10s
      retries: 5

volumes:
  postgres_data:
  redis_data:
  medplum_binary:
```

---

## Environment Variables

### Essential Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `MEDPLUM_PORT` | Server port | `8103` |
| `MEDPLUM_BASE_URL` | Server URL (used by clients) | `http://localhost:8103/` or `https://api.yourdomain.com/` |
| `MEDPLUM_APP_BASE_URL` | Web admin URL | `http://localhost:3000/` |

### Database Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `MEDPLUM_DATABASE_HOST` | PostgreSQL host | `postgres` (Docker service name) |
| `MEDPLUM_DATABASE_PORT` | PostgreSQL port | `5432` |
| `MEDPLUM_DATABASE_DBNAME` | Database name | `medplum` |
| `MEDPLUM_DATABASE_USERNAME` | Database user | `medplum` |
| `MEDPLUM_DATABASE_PASSWORD` | Database password | `your-secure-password` |

### Redis Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `MEDPLUM_REDIS_HOST` | Redis host | `redis` (Docker service name) |
| `MEDPLUM_REDIS_PORT` | Redis port | `6379` |
| `MEDPLUM_REDIS_PASSWORD` | Redis password | `your-redis-password` |

### Storage Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `MEDPLUM_STORAGE_BASE_URL` | Storage base URL | `http://localhost:8103/storage/` |
| `MEDPLUM_BINARY_STORAGE` | Where to store files | `file:./binary/` or `s3://bucket-name` |

### API Settings

| Variable | Description | Example |
|----------|-------------|---------|
| `MEDPLUM_ALLOWED_ORIGINS` | CORS allowed origins | `*` or `https://yourdomain.com` |
| `MEDPLUM_INTROSPECTION_ENABLED` | Enable GraphQL introspection | `true` or `false` |

---

## Starting the Services

### Step 1: Prepare Environment

Create a `.env` file to manage secrets (optional but recommended):

```env
# .env
POSTGRES_PASSWORD=medplum_secure_password_change_this
REDIS_PASSWORD=redis_secure_password_change_this
MEDPLUM_BASE_URL=http://localhost:8103/
MEDPLUM_APP_BASE_URL=http://localhost:3000/
```

### Step 2: Start All Services

```bash
# Start in background
docker-compose up -d

# View logs
docker-compose logs -f

# View specific service logs
docker-compose logs -f medplum-server
```

**Expected output:**

```
✓ postgres is running and healthy
✓ redis is running and healthy
✓ medplum-server is running and healthy
```

### Step 3: Initialize Database

The first time you run the server, it automatically initializes:

- **Database schema** - Creates all FHIR tables
- **Default admin user** - `admin@example.com` / `medplum`
- **Test data** - Sample patients, practitioners, encounters
- **FHIR resources** - All supported FHIR resource types

**This happens automatically** on first startup. No manual migration needed.

---

## Verification

### Check Services Running

```bash
# List running containers
docker-compose ps

# Expected output:
# NAME                COMMAND             STATUS
# medplum-postgres    docker-entrypoint   Up (healthy)
# medplum-redis       redis-server        Up (healthy)
# medplum-server      node server.js      Up (healthy)
```

### Test API Endpoints

```bash
# Health check
curl http://localhost:8103/healthcheck

# Expected response:
# {"ok":true,"version":"5.0.10"}

# List patients (without auth, returns empty)
curl http://localhost:8103/fhir/R4/Patient

# Expected response:
# {"resourceType":"Bundle","type":"searchset","total":0,"entry":[]}
```

### Access Admin UI

If you also run the web admin panel:

```bash
# Terminal 1: Medplum backend (already running)
docker-compose up -d

# Terminal 2: Web admin panel
cd packages/web-admin
npm install
npm run dev

# Access at http://localhost:5173
# Login with admin@example.com / medplum
```

---

## Accessing the Backend

### From Local Mobile App

```env
# In mobile app .env
REACT_APP_MEDPLUM_BASE_URL=http://localhost:8103
```

### From Local Web Admin

```env
# In web admin .env
VITE_MEDPLUM_BASE_URL=http://localhost:8103
```

### From Remote Clients (Production)

Update `MEDPLUM_BASE_URL` in docker-compose.yml:

```yaml
environment:
  MEDPLUM_BASE_URL: 'https://api.yourdomain.com/'
  MEDPLUM_APP_BASE_URL: 'https://admin.yourdomain.com/'
```

Then mobile app and web admin connect to your domain:

```env
# Mobile app
REACT_APP_MEDPLUM_BASE_URL=https://api.yourdomain.com

# Web admin
VITE_MEDPLUM_BASE_URL=https://api.yourdomain.com
```

---

## Production Configuration

### Security Best Practices

1. **Change Default Passwords**

```yaml
environment:
  MEDPLUM_DATABASE_PASSWORD: 'your-strong-db-password'
  MEDPLUM_REDIS_PASSWORD: 'your-strong-redis-password'
```

2. **Set Correct CORS Origins**

```yaml
environment:
  MEDPLUM_ALLOWED_ORIGINS: 'https://yourdomain.com,https://admin.yourdomain.com'
```

3. **Use HTTPS**

```yaml
environment:
  MEDPLUM_BASE_URL: 'https://api.yourdomain.com/'
```

4. **Disable Introspection in Production**

```yaml
environment:
  MEDPLUM_INTROSPECTION_ENABLED: 'false'
```

5. **Use External Database** (instead of Docker)

For production, use a managed database service (AWS RDS, Google Cloud SQL, Azure Database):

```yaml
environment:
  MEDPLUM_DATABASE_HOST: 'prod-postgres.example.com'
  MEDPLUM_DATABASE_PORT: '5432'
  MEDPLUM_DATABASE_DBNAME: 'medplum_prod'
  MEDPLUM_DATABASE_USERNAME: 'medplum_user'
  MEDPLUM_DATABASE_PASSWORD: 'secure-password-from-vault'
```

6. **Use External Redis** (instead of Docker)

For production, use a managed Redis service (AWS ElastiCache, Google Cloud Memorystore):

```yaml
environment:
  MEDPLUM_REDIS_HOST: 'prod-redis.example.com'
  MEDPLUM_REDIS_PORT: '6379'
  MEDPLUM_REDIS_PASSWORD: 'secure-redis-password'
```

7. **Set Up Reverse Proxy** (Nginx/Traefik)

```nginx
# Nginx example
server {
    listen 443 ssl;
    server_name api.yourdomain.com;

    ssl_certificate /etc/letsencrypt/live/yourdomain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/yourdomain.com/privkey.pem;

    location / {
        proxy_pass http://localhost:8103;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

### Production docker-compose.yml

```yaml
version: '3.8'

services:
  medplum-server:
    image: medplum/medplum-server:latest
    restart: always
    ports:
      - '127.0.0.1:8103:8103'  # Only localhost
    environment:
      MEDPLUM_PORT: '8103'
      MEDPLUM_BASE_URL: 'https://api.yourdomain.com/'
      MEDPLUM_APP_BASE_URL: 'https://admin.yourdomain.com/'

      MEDPLUM_DATABASE_HOST: 'your-prod-postgres-host'
      MEDPLUM_DATABASE_PASSWORD: '${DB_PASSWORD}'
      
      MEDPLUM_REDIS_HOST: 'your-prod-redis-host'
      MEDPLUM_REDIS_PASSWORD: '${REDIS_PASSWORD}'

      MEDPLUM_ALLOWED_ORIGINS: 'https://yourdomain.com,https://admin.yourdomain.com'
      MEDPLUM_INTROSPECTION_ENABLED: 'false'
```

---

## Troubleshooting

### Services Not Starting

```bash
# Check logs
docker-compose logs medplum-server

# Restart services
docker-compose down
docker-compose up -d
```

### Port Already in Use

```bash
# Find process using port 8103
lsof -i :8103

# Kill the process
kill -9 <PID>

# Or change port in docker-compose.yml
ports:
  - '8104:8103'  # Use 8104 instead
```

### Database Connection Failed

```bash
# Check PostgreSQL is healthy
docker-compose logs postgres

# Verify credentials
docker-compose exec postgres psql -U medplum -d medplum -c "SELECT 1"
```

### Redis Connection Failed

```bash
# Check Redis is running
docker-compose logs redis

# Verify connection
docker-compose exec redis redis-cli -a redis_password ping
```

### Medplum Server Not Ready

```bash
# Check health
curl http://localhost:8103/healthcheck

# View detailed logs
docker-compose logs -f medplum-server | grep -E "error|ERROR"
```

### Clear Everything and Start Fresh

```bash
# Stop and remove all containers/volumes
docker-compose down -v

# Remove Medplum server image to get latest
docker rmi medplum/medplum-server:latest

# Start fresh
docker-compose up -d
```

---

## Next Steps

1. **Connect Mobile App** - Point to `http://localhost:8103` (or your production URL)
2. **Connect Web Admin** - Point to `http://localhost:8103` (or your production URL)
3. **Create Users** - Use admin panel to create practitioners and patients
4. **Configure OAuth** - Set up OAuth 2.0 for external authentication
5. **Monitor Logs** - Set up log aggregation (ELK stack, CloudWatch, etc.)
6. **Backup Database** - Set up automated PostgreSQL backups
7. **Monitor Performance** - Use Docker stats and APM tools

---

## Useful Commands

```bash
# View all service logs
docker-compose logs -f

# View specific service logs
docker-compose logs -f medplum-server

# Restart all services
docker-compose restart

# Restart specific service
docker-compose restart medplum-server

# Stop all services (keep data)
docker-compose stop

# Destroy all services and data
docker-compose down -v

# View resource usage
docker stats

# Execute command in container
docker-compose exec medplum-server npm run migrate

# View environment variables
docker-compose config
```

---

**Last Updated:** January 2026  
**Medplum Version:** 5.0.10  
**Docker Image:** medplum/medplum-server:latest
