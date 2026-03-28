# Disaster Recovery Guide

This guide outlines procedures for recovering from various disaster scenarios in the Odoo deployment.

## Recovery Objectives

- **RTO (Recovery Time Objective)**: < 4 hours
- **RPO (Recovery Point Objective)**: < 1 hour (based on backup frequency)

## Backup Verification

Before a disaster occurs, regularly verify backups:

```bash
# List available backups
ls -lh /backups/database/
ls -lh /backups/filestore/

# Verify backup integrity
gunzip -t /backups/database/odoo_db_*.sql.gz
tar -tzf /backups/filestore/odoo_filestore_*.tar.gz > /dev/null
```

## Recovery Scenarios

### Scenario 1: Complete Server Failure

**Situation**: Server is completely lost or inaccessible.

**Recovery Steps**:

1. **Provision New Server**
   ```bash
   # Use Ansible to provision new server
   ansible-playbook -i ansible/inventory/hosts ansible/playbooks/site.yml
   ```

2. **Restore Project**
   ```bash
   # Clone or copy project to new server
   git clone <repository-url>
   cd project_devops
   ```

3. **Restore Backups**
   ```bash
   # Restore database
   ./scripts/backup/restore-database.sh <backup-file>
   
   # Restore filestore
   ./scripts/backup/restore-filestore.sh <backup-file>
   ```

4. **Deploy Services**
   ```bash
   ./scripts/deployment/deploy.sh
   ```

5. **Verify Functionality**
   - Access Odoo web interface
   - Verify data integrity
   - Test critical functions

### Scenario 2: Database Corruption

**Situation**: Database is corrupted but server is operational.

**Recovery Steps**:

1. **Stop Services**
   ```bash
   docker compose stop odoo
   ```

2. **Identify Last Good Backup**
   ```bash
   ls -lt /backups/database/ | head -5
   ```

3. **Restore Database**
   ```bash
   ./scripts/backup/restore-database.sh <backup-file>
   ```

4. **Start Services**
   ```bash
   docker compose start odoo
   ```

5. **Verify Data**
   - Check Odoo interface
   - Verify recent transactions
   - Test database queries

### Scenario 3: Data Loss (Accidental Deletion)

**Situation**: Data was accidentally deleted but database is operational.

**Recovery Steps**:

1. **Stop Odoo Service**
   ```bash
   docker compose stop odoo
   ```

2. **Restore from Point-in-Time Backup**
   ```bash
   # Use most recent backup before deletion
   ./scripts/backup/restore-database.sh <backup-file>
   ```

3. **Selective Data Recovery** (if possible)
   - Export specific records from backup
   - Import into current database
   - Verify data integrity

4. **Start Services**
   ```bash
   docker compose start odoo
   ```

### Scenario 4: Filestore Loss

**Situation**: Filestore (attachments) is lost but database is intact.

**Recovery Steps**:

1. **Stop Odoo Service**
   ```bash
   docker compose stop odoo
   ```

2. **Restore Filestore**
   ```bash
   ./scripts/backup/restore-filestore.sh <backup-file>
   ```

3. **Verify Permissions**
   ```bash
   docker compose exec odoo chown -R odoo:odoo /var/lib/odoo
   ```

4. **Start Services**
   ```bash
   docker compose start odoo
   ```

### Scenario 5: Configuration Loss

**Situation**: Configuration files are lost or corrupted.

**Recovery Steps**:

1. **Restore Configuration**
   ```bash
   # Restore from backup or version control
   git checkout config/.env
   git checkout docker-compose.yml
   ```

2. **Update Environment Variables**
   ```bash
   nano config/.env
   ```

3. **Restart Services**
   ```bash
   docker compose down
   docker compose up -d
   ```

## Recovery Procedures

### Database Restoration

```bash
# Restore database from backup
./scripts/backup/restore-database.sh /backups/database/odoo_db_20240101_020000.sql.gz
```

The restore script will:
1. Stop Odoo service
2. Drop existing database (if needed)
3. Create new database
4. Restore from backup
5. Start Odoo service

### Filestore Restoration

```bash
# Restore filestore from backup
./scripts/backup/restore-filestore.sh /backups/filestore/odoo_filestore_20240101_020000.tar.gz
```

The restore script will:
1. Stop Odoo service
2. Backup current filestore (if exists)
3. Extract backup to filestore location
4. Set proper permissions
5. Start Odoo service

## Testing Recovery Procedures

Regularly test recovery procedures:

1. **Monthly Recovery Test**
   - Restore to test environment
   - Verify data integrity
   - Document any issues

2. **Quarterly Disaster Drill**
   - Simulate complete failure
   - Execute full recovery
   - Measure RTO and RPO
   - Update procedures based on findings

## Prevention

To minimize disaster impact:

1. **Regular Backups**
   - Automated daily backups
   - Off-site backup storage
   - Multiple backup retention

2. **Monitoring**
   - Disk space alerts
   - Service health checks
   - Backup verification alerts

3. **Documentation**
   - Keep procedures updated
   - Document all changes
   - Maintain runbooks

## Emergency Contacts

Maintain a list of emergency contacts:
- System Administrator
- Database Administrator
- Odoo Support
- Hosting Provider Support

## Post-Recovery

After recovery:

1. **Document Incident**
   - What happened
   - Recovery steps taken
   - Time to recover
   - Lessons learned

2. **Review and Improve**
   - Update procedures
   - Improve monitoring
   - Enhance backups

3. **Notify Stakeholders**
   - Inform users of downtime
   - Provide status updates
   - Document resolution
