#!/bin/bash

# Complete backup script - backs up both database and filestore
# This script should be run regularly via cron

set -e

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Load environment variables
if [ -f "$PROJECT_ROOT/config/.env" ]; then
    set -a
    source "$PROJECT_ROOT/config/.env"
    set +a
fi

# Backup database
log_info "Starting database backup..."
if "$SCRIPT_DIR/backup-database.sh"; then
    log_info "Database backup completed"
else
    log_error "Database backup failed"
    exit 1
fi

# Backup filestore
log_info "Starting filestore backup..."
if "$SCRIPT_DIR/backup-filestore.sh"; then
    log_info "Filestore backup completed"
else
    log_error "Filestore backup failed"
    exit 1
fi

log_info "All backups completed successfully"
