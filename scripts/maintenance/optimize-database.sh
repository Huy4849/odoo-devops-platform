#!/bin/bash

# Database optimization script for PostgreSQL
# Performs VACUUM and ANALYZE operations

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

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Get PostgreSQL container
get_pg_container() {
    docker ps --filter "name=postgres" --format "{{.Names}}" | head -n1
}

# Optimize database
optimize_database() {
    local pg_container=$(get_pg_container)
    
    if [ -z "$pg_container" ]; then
        log_error "PostgreSQL container not found"
        return 1
    fi
    
    log_info "Starting database optimization..."
    log_info "Container: $pg_container"
    log_info "Database: $POSTGRES_DB"
    
    # VACUUM ANALYZE
    log_info "Running VACUUM ANALYZE..."
    docker exec "$pg_container" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "VACUUM ANALYZE;"
    
    # VACUUM FULL (optional, more aggressive)
    if [ "${1:-}" = "--full" ]; then
        log_warn "Running VACUUM FULL (this may take a while and lock tables)..."
        docker exec "$pg_container" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "VACUUM FULL;"
    fi
    
    # Reindex (optional)
    if [ "${1:-}" = "--reindex" ] || [ "${2:-}" = "--reindex" ]; then
        log_info "Rebuilding indexes..."
        docker exec "$pg_container" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "REINDEX DATABASE $POSTGRES_DB;"
    fi
    
    log_info "Database optimization completed"
}

# Show database statistics
show_stats() {
    local pg_container=$(get_pg_container)
    
    if [ -z "$pg_container" ]; then
        log_error "PostgreSQL container not found"
        return 1
    fi
    
    log_info "Database statistics:"
    docker exec "$pg_container" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "
        SELECT 
            schemaname,
            tablename,
            pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
        FROM pg_tables
        WHERE schemaname = 'public'
        ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC
        LIMIT 10;
    "
}

# Main function
main() {
    log_info "Starting database maintenance..."
    
    if [ "${1:-}" = "--stats" ]; then
        show_stats
    else
        optimize_database "$@"
        show_stats
    fi
    
    log_info "Maintenance completed"
}

# Run main function
main "$@"
