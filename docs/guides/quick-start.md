# Quick Start Guide

This guide provides a streamlined path to deploy Odoo using this DevOps project.

## Prerequisites

Before starting, ensure you have:

- A Linux server (Ubuntu 20.04+ recommended) with root or sudo access
- Domain name pointing to your server IP (for SSL)
- SSH access to the server
- Basic knowledge of Linux command line

## Step 1: Clone and Setup

```bash
# Clone the repository
git clone <repository-url>
cd project_devops

# Run initial setup
./scripts/setup.sh
```

## Step 2: Configure Environment

```bash
# Copy environment template
cp config/env.example config/.env

# Edit configuration
nano config/.env
```

**Important**: Update at minimum:
- `POSTGRES_PASSWORD` - Strong database password
- `ODOO_ADMIN_PASSWORD` - Odoo master password
- `DOMAIN_NAME` - Your domain name
- `SSL_EMAIL` - Email for SSL certificates

## Step 3: Server Provisioning (Optional)

If deploying to a fresh server, use Ansible to provision it:

```bash
# Update inventory
cp ansible/inventory/hosts.example ansible/inventory/hosts
nano ansible/inventory/hosts

# Run provisioning
ansible-playbook -i ansible/inventory/hosts ansible/playbooks/site.yml
```

## Step 4: Deploy Odoo

```bash
# Run deployment script
./scripts/deployment/deploy.sh
```

This will:
- Build Docker images
- Start all services
- Wait for health checks
- Display access information

## Step 5: Setup SSL (Recommended)

```bash
# Setup Let's Encrypt SSL
sudo ./security/ssl/setup-letsencrypt.sh
```

## Step 6: Access Odoo

1. Open your browser and navigate to: `https://your-domain.com`
2. Complete the Odoo initial setup wizard
3. Create your first database and user

## Step 7: Configure Backups

```bash
# Test backup
./scripts/backup/backup-all.sh

# Setup automated backups (add to crontab)
crontab -e
# Add: 0 2 * * * /path/to/project/scripts/backup/backup-all.sh
```

## Step 8: Setup Monitoring (Optional)

Follow the Phase 4 documentation to set up Prometheus and Grafana for monitoring.

## Verification

Verify everything is working:

```bash
# Check service status
docker compose ps

# Check logs
docker compose logs -f

# Test backup
./scripts/backup/backup-database.sh
```

## Troubleshooting

### Services not starting
- Check Docker is running: `docker info`
- Review logs: `docker compose logs`
- Verify environment variables in `config/.env`

### SSL certificate issues
- Ensure domain points to server IP
- Check firewall allows ports 80 and 443
- Review Let's Encrypt rate limits

### Database connection errors
- Verify PostgreSQL container is running
- Check database credentials in `.env`
- Review PostgreSQL logs: `docker compose logs postgres`

## Next Steps

- Review phase-specific documentation in `docs/phases/`
- Configure monitoring (Phase 4)
- Set up CI/CD pipeline (Phase 3)
- Review security hardening (Phase 5)

## Support

For detailed information, refer to:
- Phase documentation: `docs/phases/`
- Architecture docs: `docs/architecture/`
- Operational guides: `docs/guides/`
