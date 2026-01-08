# Nextcloud Docker Setup

A Docker-based Nextcloud installation with PostgreSQL database and Redis cache.

## Overview

This project provides a complete Nextcloud setup using Docker Compose with:
- **Nextcloud**: File hosting and collaboration platform
- **PostgreSQL**: Reliable database backend
- **Redis**: Performance caching and session storage

## Services

| Service | Image | Port | Purpose |
|---------|-------|------|---------|
| nextcloud | nextcloud:latest | 8080:80 | Main application |
| db | postgres:15-alpine | - | Database |
| redis | redis:alpine | - | Cache/Sessions |

## Quick Start

### Option 1: Automated Installation (Recommended)

1. **Run the installation script:**
   ```bash
   ./install.sh
   ```
   
   This script will automatically:
   - Install Docker and Docker Compose (if not present)
   - Set up proper permissions
   - Deploy Nextcloud with all services
   - Provide access URL

2. **Access Nextcloud:**
   Open your browser and navigate to `http://localhost:8080`

3. **Initial Setup:**
   - Create an admin account
   - Configure storage and database settings (already pre-configured)

### Option 2: Manual Installation

1. **Prerequisites:**
   - Docker and Docker Compose installed
   - User added to docker group

2. **Start the services:**
   ```bash
   docker-compose up -d
   ```

3. **Access Nextcloud:**
   Open your browser and navigate to `http://localhost:8080`

## Configuration

### Environment Variables

- `POSTGRES_DB`: Database name (nextcloud)
- `POSTGRES_USER`: Database user (nextcloud)
- `POSTGRES_PASSWORD`: Database password (encrypted)
- `REDIS_HOST`: Redis service hostname
- `NEXTCLOUD_TRUSTED_DOMAINS`: Trusted domain for access

### Volumes

- `db_data`: PostgreSQL data persistence
- `nextcloud_data`: Nextcloud application data

## Kubernetes Installation

### Prerequisites
- Kubernetes cluster (local or cloud)
- kubectl configured and working
- Ingress controller (optional, for domain access)

### Quick Start with Kubernetes

1. **Run the Kubernetes installation script:**
   ```bash
   ./k8s/k8s-install.sh
   ```

2. **Access Nextcloud:**
   - Via Ingress: `http://nextcloud.local` (or your configured domain)
   - Via LoadBalancer: Check external IP with `kubectl get svc -n nextcloud`

### Manual Kubernetes Deployment

1. **Generate passwords and update secrets:**
   ```bash
   # Generate base64 encoded passwords
   echo -n "your-postgres-password" | base64
   echo -n "your-admin-password" | base64
   
   # Update k8s/secret.yaml with encoded values
   ```

2. **Apply manifests:**
   ```bash
   kubectl apply -f k8s/namespace.yaml
   kubectl apply -f k8s/configmap.yaml
   kubectl apply -f k8s/secret.yaml
   kubectl apply -f k8s/postgres-pvc.yaml
   kubectl apply -f k8s/nextcloud-pvc.yaml
   kubectl apply -f k8s/postgres-service.yaml
   kubectl apply -f k8s/redis-service.yaml
   kubectl apply -f k8s/nextcloud-service.yaml
   kubectl apply -f k8s/postgres-deployment.yaml
   kubectl apply -f k8s/redis-deployment.yaml
   kubectl apply -f k8s/nextcloud-deployment.yaml
   kubectl apply -f k8s/ingress.yaml
   ```

3. **Monitor deployment:**
   ```bash
   kubectl get pods -n nextcloud -w
   ```

### Kubernetes Components

| Component | Purpose | Manifest |
|-----------|---------|----------|
| Namespace | Isolation | `namespace.yaml` |
| ConfigMap | Configuration | `configmap.yaml` |
| Secrets | Passwords | `secret.yaml` |
| PVCs | Storage | `postgres-pvc.yaml`, `nextcloud-pvc.yaml` |
| Deployments | Pods | `postgres-deployment.yaml`, `redis-deployment.yaml`, `nextcloud-deployment.yaml` |
| Services | Networking | `postgres-service.yaml`, `redis-service.yaml`, `nextcloud-service.yaml` |
| Ingress | External Access | `ingress.yaml` |

## Installation Script

The `install.sh` script provides automated installation for multiple operating systems:

### Supported Systems
- **Linux**: Debian/Ubuntu, RedHat/CentOS, Arch Linux
- **macOS**: Docker Desktop (manual download required)

### Script Features
- Automatic OS detection
- Docker and Docker Compose installation
- User permission setup
- Service verification
- Nextcloud deployment

### Usage
```bash
# Make executable (if needed)
chmod +x install.sh

# Run installation
./install.sh
```

## Management Commands

```bash
# Start services
docker-compose up -d

# Stop services
docker-compose down

# View logs
docker-compose logs -f

# Update Nextcloud
docker-compose pull nextcloud
docker-compose up -d
```

## Security Notes

- The database password is stored in the compose file
- Consider using environment variables or secrets for production
- Update trusted domains as needed for your deployment
- Regular backups of `nextcloud_data` and `db_data` volumes are recommended

## Troubleshooting

- **Cannot access Nextcloud**: Check if port 8080 is available
- **Database connection errors**: Ensure PostgreSQL container is running
- **Performance issues**: Verify Redis container is operational

## Support

For Nextcloud documentation: https://docs.nextcloud.com/

## License

This setup follows the licenses of the respective Docker images used.
