#!/bin/bash

# Database backup script for Odoo PostgreSQL
# This script performs automated database backups

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Load environment variables
if [ -f "$PROJECT_ROOT/config/.env" ]; then
    set -a
    source "$PROJECT_ROOT/config/.env"
    set +a
fi

# Default values
BACKUP_RETENTION_DAYS=${BACKUP_RETENTION_DAYS:-30}
BACKUP_STORAGE_PATH=${BACKUP_STORAGE_PATH:-/backups}
BACKUP_ENCRYPTION=${BACKUP_ENCRYPTION:-false}
POSTGRES_DB=${POSTGRES_DB:-odoo}
POSTGRES_USER=${POSTGRES_USER:-odoo}
POSTGRES_PASSWORD=${POSTGRES_PASSWORD:-changeme}

# Logging functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Create backup directory
create_backup_dir() {
    local backup_dir="$BACKUP_STORAGE_PATH/database"
    mkdir -p "$backup_dir"
    echo "$backup_dir"
}

# Perform database backup
backup_database() {
    local backup_dir=$(create_backup_dir)
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local backup_file="$backup_dir/odoo_db_${timestamp}.sql.gz"
    
    log_info "Starting database backup..."
    log_info "Database: $POSTGRES_DB"
    log_info "Backup file: $backup_file"
    
    # Get PostgreSQL container name
    local pg_container=$(docker ps --filter "name=postgres" --format "{{.Names}}" | head -n1)
    
    if [ -z "$pg_container" ]; then
        log_error "PostgreSQL container not found"
        return 1
    fi
    
    # Perform backup
    if docker exec "$pg_container" pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" | gzip > "$backup_file"; then
        log_info "Database backup completed successfully"
        
        # Encrypt if enabled
        if [ "$BACKUP_ENCRYPTION" = "true" ] && [ -n "$BACKUP_ENCRYPTION_KEY" ]; then
            log_info "Encrypting backup..."
            openssl enc -aes-256-cbc -salt -in "$backup_file" -out "${backup_file}.enc" -pass pass:"$BACKUP_ENCRYPTION_KEY"
            rm "$backup_file"
            backup_file="${backup_file}.enc"
            log_info "Backup encrypted: $backup_file"
        fi
        
        # Verify backup file
        if [ -f "$backup_file" ] && [ -s "$backup_file" ]; then
            local file_size=$(du -h "$backup_file" | cut -f1)
            log_info "Backup file size: $file_size"
            echo "$backup_file"
            return 0
        else
            log_error "Backup file verification failed"
            return 1
        fi
    else
        log_error "Database backup failed"
        return 1
    fi
}

# Clean old backups
clean_old_backups() {
    local backup_dir=$(create_backup_dir)
    log_info "Cleaning backups older than $BACKUP_RETENTION_DAYS days..."
    
    find "$backup_dir" -name "odoo_db_*.sql.gz*" -type f -mtime +$BACKUP_RETENTION_DAYS -delete
    
    local remaining=$(find "$backup_dir" -name "odoo_db_*.sql.gz*" -type f | wc -l)
    log_info "Remaining backups: $remaining"
}

# Main function
main() {
    log_info "Starting database backup process..."
    
    if backup_database; then
        clean_old_backups
        log_info "Backup process completed successfully"
        return 0
    else
        log_error "Backup process failed"
        return 1
    fi
}

# Run main function
main "$@"
