#!/bin/bash

# Odoo filestore backup script
# This script backs up Odoo filestore and custom addons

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
    local backup_dir="$BACKUP_STORAGE_PATH/filestore"
    mkdir -p "$backup_dir"
    echo "$backup_dir"
}

# Backup filestore
backup_filestore() {
    local backup_dir=$(create_backup_dir)
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local backup_file="$backup_dir/odoo_filestore_${timestamp}.tar.gz"
    
    log_info "Starting filestore backup..."
    log_info "Backup file: $backup_file"
    
    # Get Odoo container name
    local odoo_container=$(docker ps --filter "name=odoo" --format "{{.Names}}" | head -n1)
    
    if [ -z "$odoo_container" ]; then
        log_error "Odoo container not found"
        return 1
    fi
    
    # Create temporary directory for backup
    local temp_dir=$(mktemp -d)
    
    # Copy filestore from container
    log_info "Copying filestore from container..."
    docker cp "$odoo_container:/var/lib/odoo" "$temp_dir/filestore"
    
    # Copy custom addons if they exist
    if docker exec "$odoo_container" test -d /mnt/extra-addons; then
        log_info "Copying custom addons..."
        docker cp "$odoo_container:/mnt/extra-addons" "$temp_dir/addons"
    fi
    
    # Create tar archive
    log_info "Creating archive..."
    tar -czf "$backup_file" -C "$temp_dir" .
    
    # Cleanup temp directory
    rm -rf "$temp_dir"
    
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
}

# Clean old backups
clean_old_backups() {
    local backup_dir=$(create_backup_dir)
    log_info "Cleaning backups older than $BACKUP_RETENTION_DAYS days..."
    
    find "$backup_dir" -name "odoo_filestore_*.tar.gz*" -type f -mtime +$BACKUP_RETENTION_DAYS -delete
    
    local remaining=$(find "$backup_dir" -name "odoo_filestore_*.tar.gz*" -type f | wc -l)
    log_info "Remaining backups: $remaining"
}

# Main function
main() {
    log_info "Starting filestore backup process..."
    
    if backup_filestore; then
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
