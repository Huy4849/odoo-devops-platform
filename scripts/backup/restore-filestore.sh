#!/bin/bash

# Filestore restoration script
# Restores Odoo filestore from backup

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

BACKUP_ENCRYPTION=${BACKUP_ENCRYPTION:-false}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check backup file
check_backup_file() {
    local backup_file=$1
    
    if [ -z "$backup_file" ]; then
        log_error "Backup file not specified"
        echo "Usage: $0 <backup-file>"
        exit 1
    fi
    
    if [ ! -f "$backup_file" ]; then
        log_error "Backup file not found: $backup_file"
        exit 1
    fi
    
    log_info "Backup file: $backup_file"
}

# Decrypt backup if needed
decrypt_backup() {
    local backup_file=$1
    local decrypted_file="${backup_file}.decrypted"
    
    if [[ "$backup_file" == *.enc ]]; then
        log_info "Decrypting backup..."
        
        if [ -z "$BACKUP_ENCRYPTION_KEY" ]; then
            log_error "BACKUP_ENCRYPTION_KEY not set"
            exit 1
        fi
        
        openssl enc -d -aes-256-cbc -in "$backup_file" -out "$decrypted_file" -pass pass:"$BACKUP_ENCRYPTION_KEY"
        echo "$decrypted_file"
    else
        echo "$backup_file"
    fi
}

# Restore filestore
restore_filestore() {
    local backup_file=$1
    
    log_info "Starting filestore restoration..."
    log_warn "This will replace the existing filestore!"
    
    read -p "Are you sure you want to continue? (yes/no): " confirm
    if [ "$confirm" != "yes" ]; then
        log_info "Restoration cancelled"
        exit 0
    fi
    
    # Get Odoo container
    local odoo_container=$(docker ps --filter "name=odoo" --format "{{.Names}}" | head -n1)
    
    if [ -z "$odoo_container" ]; then
        log_error "Odoo container not found"
        exit 1
    fi
    
    # Stop Odoo service
    log_info "Stopping Odoo service..."
    docker compose -f "$PROJECT_ROOT/docker-compose.yml" stop odoo || true
    
    # Backup current filestore (if exists)
    if docker exec "$odoo_container" test -d /var/lib/odoo; then
        log_info "Backing up current filestore..."
        local backup_timestamp=$(date +%Y%m%d_%H%M%S)
        docker exec "$odoo_container" tar -czf "/tmp/filestore_backup_${backup_timestamp}.tar.gz" -C /var/lib/odoo .
        docker cp "$odoo_container:/tmp/filestore_backup_${backup_timestamp}.tar.gz" "/tmp/"
        log_info "Current filestore backed up to /tmp/filestore_backup_${backup_timestamp}.tar.gz"
    fi
    
    # Create temporary directory
    local temp_dir=$(mktemp -d)
    
    # Extract backup
    log_info "Extracting backup..."
    tar -xzf "$backup_file" -C "$temp_dir"
    
    # Copy filestore to container
    log_info "Restoring filestore..."
    if [ -d "$temp_dir/filestore" ]; then
        docker cp "$temp_dir/filestore" "$odoo_container:/var/lib/odoo"
    fi
    
    # Copy addons if present
    if [ -d "$temp_dir/addons" ]; then
        log_info "Restoring custom addons..."
        docker cp "$temp_dir/addons" "$odoo_container:/mnt/extra-addons"
    fi
    
    # Set permissions
    log_info "Setting permissions..."
    docker exec "$odoo_container" chown -R odoo:odoo /var/lib/odoo
    if docker exec "$odoo_container" test -d /mnt/extra-addons; then
        docker exec "$odoo_container" chown -R odoo:odoo /mnt/extra-addons
    fi
    
    # Cleanup
    rm -rf "$temp_dir"
    
    # Start Odoo service
    log_info "Starting Odoo service..."
    docker compose -f "$PROJECT_ROOT/docker-compose.yml" start odoo
    
    log_info "Filestore restoration completed"
}

# Main function
main() {
    local backup_file=$1
    
    check_backup_file "$backup_file"
    
    local processed_file=$(decrypt_backup "$backup_file")
    
    restore_filestore "$processed_file"
    
    # Cleanup decrypted file if created
    if [[ "$processed_file" == *.decrypted ]]; then
        rm -f "$processed_file"
    fi
    
    log_info "Restoration process completed successfully"
}

# Run main function
main "$@"
