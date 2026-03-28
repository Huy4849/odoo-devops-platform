# Operational Procedures

This guide covers day-to-day operational procedures for managing the Odoo deployment.

## Daily Operations

### Service Status Check

```bash
# Check all services
docker compose ps

# Check specific service logs
docker compose logs -f odoo
docker compose logs -f postgres
docker compose logs -f nginx
```

### Health Checks

```bash
# Check Odoo health
curl -f http://localhost:8069/web/health

# Check Nginx
curl -f http://localhost/health

# Check database connectivity
docker compose exec postgres pg_isready -U odoo
```

## Weekly Operations

### Database Maintenance

```bash
# Optimize database
./scripts/maintenance/optimize-database.sh

# Check database size
docker compose exec postgres psql -U odoo -d odoo -c "
    SELECT pg_size_pretty(pg_database_size('odoo'));
"
```

### Backup Verification

```bash
# List backups
ls -lh /backups/database/
ls -lh /backups/filestore/

# Verify backup integrity
./scripts/backup/backup-database.sh
./scripts/backup/backup-filestore.sh
```

### Log Rotation

```bash
# Check log sizes
du -sh logs/*

# Rotate logs (if not automated)
docker compose exec odoo find /var/log/odoo -name "*.log" -mtime +7 -delete
```

## Monthly Operations

### Security Updates

```bash
# Update system packages
sudo apt update && sudo apt upgrade -y

# Update Docker images
docker compose pull
docker compose up -d
```

### Performance Review

```bash
# Check resource usage
docker stats

# Review database performance
./scripts/maintenance/optimize-database.sh --stats
```

### Certificate Renewal

```bash
# Check certificate expiration
openssl x509 -in security/ssl/fullchain.pem -noout -dates

# Renew Let's Encrypt certificate
sudo certbot renew
```

## Common Tasks

### Restart Services

```bash
# Restart all services
docker compose restart

# Restart specific service
docker compose restart odoo
```

### Update Odoo

```bash
# Pull latest code
git pull

# Rebuild and restart
docker compose build odoo
docker compose up -d odoo
```

### Add Custom Module

```bash
# Copy module to addons directory
cp -r /path/to/module docker/odoo/addons/

# Restart Odoo
docker compose restart odoo
```

### Database Backup

```bash
# Manual backup
./scripts/backup/backup-database.sh

# Full backup (database + filestore)
./scripts/backup/backup-all.sh
```

### View Logs

```bash
# All services
docker compose logs -f

# Specific service
docker compose logs -f odoo

# Last 100 lines
docker compose logs --tail=100 odoo
```

### Access Database

```bash
# PostgreSQL shell
docker compose exec postgres psql -U odoo -d odoo

# Execute SQL
docker compose exec postgres psql -U odoo -d odoo -c "SELECT COUNT(*) FROM res_users;"
```

### Access Odoo Container

```bash
# Shell access
docker compose exec odoo bash

# Execute command
docker compose exec odoo odoo --version
```

## Troubleshooting

### Service Won't Start

1. Check logs: `docker compose logs <service>`
2. Check resources: `docker stats`
3. Check configuration: `docker compose config`
4. Verify environment: `cat config/.env`

### High Memory Usage

1. Check memory limits in docker-compose.yml
2. Review Odoo worker configuration
3. Optimize database: `./scripts/maintenance/optimize-database.sh`
4. Check for memory leaks in logs

### Slow Performance

1. Check database: `./scripts/maintenance/optimize-database.sh --stats`
2. Review worker count in .env
3. Check disk I/O: `iostat -x 1`
4. Review application logs for errors

### Connection Issues

1. Check firewall: `sudo ufw status`
2. Verify ports: `netstat -tulpn | grep -E '80|443|8069'`
3. Check DNS: `nslookup your-domain.com`
4. Review Nginx logs: `docker compose logs nginx`

## Emergency Procedures

### Service Down

1. Check status: `docker compose ps`
2. View logs: `docker compose logs <service>`
3. Restart service: `docker compose restart <service>`
4. If persistent, check system resources and logs

### Database Issues

1. Check PostgreSQL logs: `docker compose logs postgres`
2. Verify connectivity: `docker compose exec postgres pg_isready`
3. Check disk space: `df -h`
4. If corrupted, restore from backup

### SSL Certificate Expired

1. Renew certificate: `sudo certbot renew`
2. Copy certificates: `sudo ./security/ssl/setup-letsencrypt.sh`
3. Restart Nginx: `docker compose restart nginx`

## Monitoring

### Check Metrics

- Access Grafana: `http://your-server:3000`
- View Prometheus: `http://your-server:9090`
- Check service health endpoints

### Set Up Alerts

- Configure alerting rules in Prometheus
- Set up notification channels
- Test alert delivery

## Documentation Updates

Keep operational procedures updated:

1. Document new procedures
2. Update troubleshooting guides
3. Record lessons learned
4. Share knowledge with team
