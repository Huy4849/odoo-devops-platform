#!/bin/bash

# Database restoration script
# Restores PostgreSQL database from backup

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

POSTGRES_DB=${POSTGRES_DB:-odoo}
POSTGRES_USER=${POSTGRES_USER:-odoo}
POSTGRES_PASSWORD=${POSTGRES_PASSWORD:-changeme}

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

# Restore database
restore_database() {
    local backup_file=$1
    
    log_info "Starting database restoration..."
    log_warn "This will replace the existing database!"
    
    read -p "Are you sure you want to continue? (yes/no): " confirm
    if [ "$confirm" != "yes" ]; then
        log_info "Restoration cancelled"
        exit 0
    fi
    
    # Get PostgreSQL container
    local pg_container=$(docker ps --filter "name=postgres" --format "{{.Names}}" | head -n1)
    
    if [ -z "$pg_container" ]; then
        log_error "PostgreSQL container not found"
        exit 1
    fi
    
    # Stop Odoo service
    log_info "Stopping Odoo service..."
    docker compose -f "$PROJECT_ROOT/docker-compose.yml" stop odoo || true
    
    # Drop and recreate database
    log_info "Dropping existing database..."
    docker exec "$pg_container" psql -U "$POSTGRES_USER" -d postgres -c "DROP DATABASE IF EXISTS $POSTGRES_DB;"
    
    log_info "Creating new database..."
    docker exec "$pg_container" psql -U "$POSTGRES_USER" -d postgres -c "CREATE DATABASE $POSTGRES_DB;"
    
    # Restore from backup
    log_info "Restoring database from backup..."
    if [[ "$backup_file" == *.gz ]]; then
        gunzip -c "$backup_file" | docker exec -i "$pg_container" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"
    else
        docker exec -i "$pg_container" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" < "$backup_file"
    fi
    
    # Start Odoo service
    log_info "Starting Odoo service..."
    docker compose -f "$PROJECT_ROOT/docker-compose.yml" start odoo
    
    log_info "Database restoration completed"
}

# Main function
main() {
    local backup_file=$1
    
    check_backup_file "$backup_file"
    
    local processed_file=$(decrypt_backup "$backup_file")
    
    restore_database "$processed_file"
    
    # Cleanup decrypted file if created
    if [[ "$processed_file" == *.decrypted ]]; then
        rm -f "$processed_file"
    fi
    
    log_info "Restoration process completed successfully"
}

# Run main function
main "$@"
