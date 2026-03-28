# Project Workflow Documentation

This document describes the complete operational workflow of the Odoo DevOps project, from initial setup through daily operations, deployment, monitoring, and disaster recovery.

## Table of Contents

1. [Initial Setup Workflow](#initial-setup-workflow)
2. [Deployment Workflow](#deployment-workflow)
3. [CI/CD Workflow](#cicd-workflow)
4. [Daily Operations Workflow](#daily-operations-workflow)
5. [Backup Workflow](#backup-workflow)
6. [Monitoring Workflow](#monitoring-workflow)
7. [Update and Maintenance Workflow](#update-and-maintenance-workflow)
8. [Disaster Recovery Workflow](#disaster-recovery-workflow)
9. [Request Flow Diagram](#request-flow-diagram)

## Initial Setup Workflow

### Step-by-Step Process

```
1. Clone Repository
   └─> git clone <repository-url>
       └─> cd project_devops

2. Run Setup Script
   └─> ./scripts/setup.sh
       ├─> Check prerequisites (Docker, Ansible, Python, Git)
       ├─> Create project directories
       ├─> Setup environment file from template
       ├─> Set file permissions
       └─> Validate Docker installation

3. Configure Environment
   └─> cp config/env.example config/.env
       └─> Edit config/.env
           ├─> Set database passwords
           ├─> Configure domain name
           ├─> Set Odoo parameters
           └─> Configure SSL settings

4. Server Provisioning (Optional - for fresh servers)
   └─> Update Ansible inventory
       └─> ansible-playbook -i ansible/inventory/hosts ansible/playbooks/site.yml
           ├─> Install Docker and Docker Compose
           ├─> Configure firewall
           ├─> Setup security hardening
           └─> Create necessary users and directories

5. Validate Configuration
   └─> ./scripts/validation/validate-project.sh
       ├─> Check project structure
       ├─> Validate configuration files
       ├─> Check Docker configurations
       └─> Verify Ansible playbooks
```

## Deployment Workflow

### Master Deployment Process

```
1. Pre-Deployment Checks
   └─> ./scripts/deployment/deploy.sh
       ├─> Check prerequisites (Docker running, config exists)
       ├─> Validate configuration
       │   ├─> Check passwords are changed
       │   ├─> Verify domain configuration
       │   └─> Validate environment variables
       └─> Setup SSL certificates (if enabled)

2. Build Phase
   └─> docker compose build
       ├─> Build Odoo image from Dockerfile
       ├─> Pull base images (PostgreSQL, Redis, Nginx)
       └─> Tag images with version

3. Service Startup
   └─> docker compose up -d
       ├─> Start PostgreSQL container
       │   ├─> Initialize database
       │   ├─> Run init scripts
       │   └─> Wait for health check
       ├─> Start Redis container
       │   ├─> Configure memory limits
       │   └─> Wait for health check
       ├─> Start Odoo container
       │   ├─> Connect to PostgreSQL
       │   ├─> Connect to Redis
       │   ├─> Load configuration
       │   └─> Start workers
       └─> Start Nginx container
           ├─> Load SSL certificates
           ├─> Configure reverse proxy
           └─> Start serving requests

4. Health Check Phase
   └─> Wait for services to be healthy
       ├─> Check PostgreSQL: pg_isready
       ├─> Check Redis: redis-cli ping
       ├─> Check Odoo: curl /web/health
       └─> Check Nginx: curl /health

5. Post-Deployment
   └─> Display deployment information
       ├─> Service status
       ├─> Access URLs
       └─> Useful commands
```

### Service Dependency Flow

```
PostgreSQL (Database)
    │
    ├─> Initialized first
    │   └─> Health check passes
    │
Redis (Cache)
    │
    ├─> Started second
    │   └─> Health check passes
    │
Odoo (Application)
    │
    ├─> Waits for PostgreSQL and Redis
    │   ├─> Connects to database
    │   ├─> Connects to cache
    │   └─> Starts application
    │
Nginx (Reverse Proxy)
    │
    └─> Waits for Odoo
        └─> Routes traffic to Odoo
```

## CI/CD Workflow

### GitHub Actions Workflow

```
1. Code Push/PR
   └─> Trigger workflow
       │
       ├─> Lint Stage
       │   ├─> Shell script linting (shellcheck)
       │   ├─> YAML linting (yamllint)
       │   └─> Ansible linting (ansible-lint)
       │
       ├─> Build Stage
       │   ├─> Setup Docker Buildx
       │   ├─> Login to Docker registry
       │   ├─> Build Docker images
       │   └─> Push images to registry
       │
       ├─> Security Scan Stage
       │   ├─> Run Trivy vulnerability scanner
       │   ├─> Check for critical vulnerabilities
       │   └─> Upload results to GitHub Security
       │
       └─> Deploy Stage (on main/production branch)
           ├─> Setup SSH connection
           ├─> Pull latest code on server
           ├─> Run deployment script
           ├─> Health check verification
           └─> Send deployment notification
```

### GitLab CI Workflow

```
1. Code Push/Merge Request
   └─> Trigger pipeline
       │
       ├─> Lint Stage
       │   └─> Validate all configuration files
       │
       ├─> Build Stage
       │   ├─> Build Docker images
       │   └─> Push to container registry
       │
       ├─> Test Stage
       │   ├─> Validate docker-compose config
       │   ├─> Start services in test environment
       │   ├─> Run health checks
       │   └─> Cleanup test environment
       │
       ├─> Security Stage
       │   └─> Run Trivy security scan
       │
       └─> Deploy Stage (manual trigger)
           ├─> Deploy to staging (manual)
           └─> Deploy to production (manual)
```

## Daily Operations Workflow

### Service Monitoring

```
Every 30 seconds:
└─> Prometheus scrapes metrics
    ├─> Odoo metrics (request rate, response time, errors)
    ├─> PostgreSQL metrics (connections, queries, size)
    ├─> Redis metrics (memory, connections, commands)
    ├─> System metrics (CPU, memory, disk, network)
    └─> Nginx metrics (requests, response codes)

Every 15 seconds:
└─> Health checks
    ├─> Docker container health checks
    ├─> Service endpoint checks
    └─> Database connectivity checks

On Alert:
└─> Alertmanager processes alerts
    ├─> Evaluate alert rules
    ├─> Group and deduplicate
    └─> Send notifications
        ├─> Email
        ├─> Slack
        └─> PagerDuty
```

### Log Aggregation Flow

```
Application Logs
    │
    ├─> Odoo logs → /var/log/odoo/odoo.log
    ├─> PostgreSQL logs → Docker logs
    ├─> Nginx logs → /var/log/nginx/
    └─> Redis logs → Docker logs
        │
        └─> Collected by logging system
            ├─> Rotated daily
            ├─> Retained for 30 days
            └─> Available for search/analysis
```

## Backup Workflow

### Automated Backup Process

```
Scheduled (Daily at 2 AM):
└─> ./scripts/backup/backup-all.sh
    │
    ├─> Database Backup
    │   └─> ./scripts/backup/backup-database.sh
    │       ├─> Stop Odoo service (optional, for consistency)
    │       ├─> pg_dump database
    │       ├─> Compress with gzip
    │       ├─> Encrypt (if enabled)
    │       ├─> Save to /backups/database/
    │       └─> Verify backup integrity
    │
    ├─> Filestore Backup
    │   └─> ./scripts/backup/backup-filestore.sh
    │       ├─> Copy filestore from container
    │       ├─> Copy custom addons
    │       ├─> Create tar archive
    │       ├─> Compress
    │       ├─> Encrypt (if enabled)
    │       ├─> Save to /backups/filestore/
    │       └─> Verify backup integrity
    │
    └─> Cleanup Old Backups
        ├─> Remove backups older than retention period
        └─> Log cleanup actions
```

### Backup Retention Policy

```
Daily Backups:
└─> Kept for 7 days
    └─> Then deleted

Weekly Backups (first backup of week):
└─> Kept for 4 weeks
    └─> Then deleted

Monthly Backups (first backup of month):
└─> Kept for 12 months
    └─> Then archived or deleted
```

## Monitoring Workflow

### Metrics Collection Flow

```
Data Sources
    │
    ├─> Odoo Application
    │   └─> Exposes metrics on /metrics endpoint
    │
    ├─> PostgreSQL
    │   └─> postgres_exporter collects metrics
    │
    ├─> Redis
    │   └─> redis_exporter collects metrics
    │
    ├─> Nginx
    │   └─> nginx_exporter collects metrics
    │
    └─> System
        └─> node_exporter collects system metrics
            │
            └─> Prometheus
                ├─> Scrapes metrics every 15-30 seconds
                ├─> Stores in time-series database
                ├─> Evaluates alerting rules
                └─> Sends alerts to Alertmanager
                    │
                    └─> Alertmanager
                        ├─> Routes alerts
                        ├─> Groups similar alerts
                        └─> Sends notifications
```

### Dashboard Visualization Flow

```
Prometheus (Data Source)
    │
    └─> Grafana
        ├─> Queries Prometheus
        ├─> Renders dashboards
        │   ├─> Odoo Overview Dashboard
        │   ├─> Database Performance Dashboard
        │   ├─> System Resources Dashboard
        │   └─> Service Health Dashboard
        └─> Displays real-time metrics
```

## Update and Maintenance Workflow

### Application Update Process

```
1. Code Update
   └─> git pull origin main
       │
       ├─> Review changes
       └─> Validate configuration changes

2. Build New Images
   └─> docker compose build
       └─> Tag with new version

3. Rolling Update
   └─> docker compose up -d --no-deps odoo
       ├─> Start new container
       ├─> Health check passes
       └─> Stop old container

4. Verify Update
   └─> Check service status
       ├─> docker compose ps
       ├─> Check logs
       └─> Test application functionality

5. Rollback (if needed)
   └─> docker compose up -d --no-deps odoo
       └─> Use previous image version
```

### Database Maintenance Workflow

```
Weekly Maintenance:
└─> ./scripts/maintenance/optimize-database.sh
    ├─> VACUUM ANALYZE
    │   ├─> Reclaim storage
    │   └─> Update statistics
    ├─> Check database size
    └─> Review performance metrics

Monthly Maintenance:
└─> ./scripts/maintenance/optimize-database.sh --full
    ├─> VACUUM FULL (if needed)
    └─> REINDEX (if needed)
```

## Disaster Recovery Workflow

### Complete Server Failure Recovery

```
1. Provision New Server
   └─> ansible-playbook -i ansible/inventory/hosts ansible/playbooks/site.yml
       └─> Setup infrastructure

2. Restore Project
   └─> git clone <repository-url>
       └─> Configure environment

3. Restore Backups
   └─> ./scripts/backup/restore-database.sh <backup-file>
       ├─> Stop services
       ├─> Drop existing database
       ├─> Create new database
       ├─> Restore from backup
       └─> Start services
   │
   └─> ./scripts/backup/restore-filestore.sh <backup-file>
       ├─> Stop services
       ├─> Backup current filestore
       ├─> Extract backup
       ├─> Set permissions
       └─> Start services

4. Deploy Services
   └─> ./scripts/deployment/deploy.sh

5. Verify Recovery
   └─> Test application
       ├─> Access web interface
       ├─> Verify data integrity
       └─> Test critical functions
```

### Database Corruption Recovery

```
1. Identify Issue
   └─> Check logs
       └─> Verify database corruption

2. Stop Services
   └─> docker compose stop odoo

3. Identify Last Good Backup
   └─> List available backups
       └─> Select appropriate backup

4. Restore Database
   └─> ./scripts/backup/restore-database.sh <backup-file>

5. Start Services
   └─> docker compose start odoo

6. Verify Data
   └─> Check application
       └─> Verify data integrity
```

## Request Flow Diagram

### User Request Processing Flow

```
Internet User
    │
    └─> DNS Resolution
        └─> Domain → Server IP
            │
            └─> Nginx (Port 443 - HTTPS)
                ├─> SSL/TLS Termination
                ├─> Rate Limiting Check
                ├─> Security Headers
                │
                └─> Route to Odoo (Port 8069)
                    │
                    ├─> Check Redis Cache
                    │   ├─> Session data
                    │   └─> Cached data
                    │
                    ├─> Process Request
                    │   ├─> Business logic
                    │   └─> Data processing
                    │
                    └─> Query PostgreSQL
                        ├─> Read data
                        ├─> Write data
                        └─> Transaction management
                            │
                            └─> Response
                                │
                                └─> Nginx
                                    └─> User Browser
```

### Internal Service Communication Flow

```
Odoo Container
    │
    ├─> PostgreSQL Container
    │   ├─> Database queries
    │   ├─> Connection pooling
    │   └─> Transaction management
    │
    ├─> Redis Container
    │   ├─> Session storage
    │   ├─> Cache lookups
    │   └─> Temporary data
    │
    └─> File System (Volumes)
        ├─> Filestore (attachments)
        ├─> Logs
        └─> Configuration
```

## Workflow Summary

### Key Workflows

1. **Setup Workflow**: One-time initialization of the project
2. **Deployment Workflow**: Automated deployment of services
3. **CI/CD Workflow**: Continuous integration and deployment
4. **Operations Workflow**: Daily monitoring and maintenance
5. **Backup Workflow**: Automated backup and retention
6. **Monitoring Workflow**: Real-time metrics and alerting
7. **Maintenance Workflow**: Regular optimization and updates
8. **Recovery Workflow**: Disaster recovery procedures

### Workflow Characteristics

- **Automated**: Most processes are scripted and automated
- **Idempotent**: Operations can be safely repeated
- **Monitored**: All workflows include monitoring and logging
- **Documented**: Each workflow has detailed documentation
- **Testable**: Workflows can be validated before execution

### Workflow Integration Points

- Setup → Deployment → Operations
- CI/CD → Deployment → Monitoring
- Operations → Backup → Recovery
- Monitoring → Alerting → Maintenance

All workflows are designed to work together seamlessly, providing a complete DevOps solution for Odoo deployment and management.
