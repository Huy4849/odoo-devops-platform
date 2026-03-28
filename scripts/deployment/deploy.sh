#!/bin/bash

# Master deployment script for Odoo DevOps project
# This script orchestrates the entire deployment process

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Load environment variables
if [ -f "$PROJECT_ROOT/config/.env" ]; then
    set -a
    source "$PROJECT_ROOT/config/.env"
    set +a
else
    echo -e "${RED}[ERROR]${NC} Environment file not found: config/.env"
    echo "Please copy config/env.example to config/.env and configure it."
    exit 1
fi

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

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    log_step "Checking prerequisites..."
    
    local errors=0
    
    if ! command -v docker >/dev/null 2>&1; then
        log_error "Docker is not installed"
        errors=$((errors + 1))
    fi
    
    if ! docker info >/dev/null 2>&1; then
        log_error "Docker daemon is not running"
        errors=$((errors + 1))
    fi
    
    if ! command -v docker-compose >/dev/null 2>&1 && ! docker compose version >/dev/null 2>&1; then
        log_error "Docker Compose is not installed"
        errors=$((errors + 1))
    fi
    
    if [ $errors -gt 0 ]; then
        log_error "Prerequisites check failed. Please fix the errors above."
        exit 1
    fi
    
    log_info "All prerequisites are met"
}

# Validate configuration
validate_config() {
    log_step "Validating configuration..."
    
    local errors=0
    
    if [ -z "$POSTGRES_PASSWORD" ] || [ "$POSTGRES_PASSWORD" = "changeme" ]; then
        log_error "POSTGRES_PASSWORD must be changed from default"
        errors=$((errors + 1))
    fi
    
    if [ -z "$ODOO_ADMIN_PASSWORD" ] || [ "$ODOO_ADMIN_PASSWORD" = "changeme" ]; then
        log_error "ODOO_ADMIN_PASSWORD must be changed from default"
        errors=$((errors + 1))
    fi
    
    if [ -z "$DOMAIN_NAME" ] || [ "$DOMAIN_NAME" = "odoo.example.com" ]; then
        log_warn "DOMAIN_NAME is not configured. SSL may not work correctly."
    fi
    
    if [ $errors -gt 0 ]; then
        log_error "Configuration validation failed. Please fix the errors above."
        exit 1
    fi
    
    log_info "Configuration is valid"
}

# Setup SSL certificates
setup_ssl() {
    log_step "Setting up SSL certificates..."
    
    if [ "$SSL_ENABLED" != "true" ]; then
        log_info "SSL is disabled. Skipping SSL setup."
        return 0
    fi
    
    local ssl_dir="$PROJECT_ROOT/security/ssl"
    mkdir -p "$ssl_dir"
    
    if [ "$SSL_PROVIDER" = "letsencrypt" ]; then
        log_info "Using Let's Encrypt for SSL certificates"
        log_warn "Please ensure your domain points to this server before running certbot"
        log_info "You can run certbot manually or use the provided script"
    else
        log_info "Using custom SSL certificates"
        if [ ! -f "$ssl_dir/fullchain.pem" ] || [ ! -f "$ssl_dir/privkey.pem" ]; then
            log_error "SSL certificates not found in $ssl_dir"
            log_error "Please place your certificates as:"
            log_error "  - $ssl_dir/fullchain.pem"
            log_error "  - $ssl_dir/privkey.pem"
            exit 1
        fi
    fi
    
    log_info "SSL setup completed"
}

# Build Docker images
build_images() {
    log_step "Building Docker images..."
    
    cd "$PROJECT_ROOT"
    
    if docker compose build; then
        log_info "Docker images built successfully"
    else
        log_error "Failed to build Docker images"
        exit 1
    fi
}

# Start services
start_services() {
    log_step "Starting services..."
    
    cd "$PROJECT_ROOT"
    
    if docker compose up -d; then
        log_info "Services started successfully"
    else
        log_error "Failed to start services"
        exit 1
    fi
}

# Wait for services to be healthy
wait_for_health() {
    log_step "Waiting for services to be healthy..."
    
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if docker compose ps | grep -q "healthy"; then
            log_info "Services are healthy"
            return 0
        fi
        
        log_info "Waiting for services... ($attempt/$max_attempts)"
        sleep 10
        attempt=$((attempt + 1))
    done
    
    log_warn "Some services may not be healthy. Check with: docker compose ps"
}

# Display deployment information
display_info() {
    log_step "Deployment Information"
    
    echo ""
    echo "Services Status:"
    docker compose ps
    
    echo ""
    echo "Access Information:"
    echo "  - Odoo Application: http://localhost:8069 (internal)"
    if [ "$SSL_ENABLED" = "true" ]; then
        echo "  - Public URL: https://${DOMAIN_NAME:-localhost}"
    else
        echo "  - Public URL: http://${DOMAIN_NAME:-localhost}"
    fi
    echo ""
    echo "Useful Commands:"
    echo "  - View logs: docker compose logs -f"
    echo "  - Stop services: docker compose down"
    echo "  - Restart services: docker compose restart"
    echo ""
}

# Main deployment function
main() {
    log_info "Starting Odoo deployment..."
    log_info "Project root: $PROJECT_ROOT"
    echo ""
    
    check_prerequisites
    validate_config
    setup_ssl
    build_images
    start_services
    wait_for_health
    display_info
    
    log_info "Deployment completed successfully!"
    log_info "Next steps:"
    log_info "1. Access Odoo and complete the initial setup"
    log_info "2. Configure monitoring (Phase 4)"
    log_info "3. Set up backups (Phase 5)"
}

# Run main function
main "$@"
