#!/bin/bash

# Odoo DevOps Project - Initial Setup Script
# This script initializes the project environment and validates prerequisites

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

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

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    local missing_deps=()
    
    if ! command_exists docker; then
        missing_deps+=("docker")
    else
        local docker_version=$(docker --version | awk '{print $3}' | sed 's/,//')
        log_info "Docker found: $docker_version"
    fi
    
    if ! command_exists docker-compose; then
        if ! command_exists docker; then
            missing_deps+=("docker-compose")
        else
            # Check if docker compose plugin is available
            if ! docker compose version >/dev/null 2>&1; then
                missing_deps+=("docker-compose")
            else
                log_info "Docker Compose found (plugin)"
            fi
        fi
    else
        local compose_version=$(docker-compose --version | awk '{print $3}' | sed 's/,//')
        log_info "Docker Compose found: $compose_version"
    fi
    
    if ! command_exists ansible; then
        missing_deps+=("ansible")
    else
        local ansible_version=$(ansible --version | head -n1 | awk '{print $2}')
        log_info "Ansible found: $ansible_version"
    fi
    
    if ! command_exists python3; then
        missing_deps+=("python3")
    else
        local python_version=$(python3 --version | awk '{print $2}')
        log_info "Python3 found: $python_version"
    fi
    
    if ! command_exists git; then
        missing_deps+=("git")
    else
        local git_version=$(git --version | awk '{print $3}')
        log_info "Git found: $git_version"
    fi
    
    if [ ${#missing_deps[@]} -gt 0 ]; then
        log_error "Missing prerequisites: ${missing_deps[*]}"
        log_error "Please install the missing dependencies before continuing."
        return 1
    fi
    
    log_info "All prerequisites are installed."
    return 0
}

# Create necessary directories
create_directories() {
    log_info "Creating project directories..."
    
    local dirs=(
        "docker/odoo"
        "docker/nginx"
        "docker/postgres"
        "docker/redis"
        "ansible/playbooks"
        "ansible/roles"
        "ansible/inventory"
        "scripts/deployment"
        "scripts/backup"
        "scripts/monitoring"
        "scripts/maintenance"
        "scripts/validation"
        "ci-cd/github-actions"
        "ci-cd/gitlab-ci"
        "monitoring/prometheus"
        "monitoring/grafana/dashboards"
        "security/ssl"
        "security/hardening"
        "security/firewall"
        "security/access"
        "security/scanning"
        "config/environments"
        "backups"
        "logs"
    )
    
    for dir in "${dirs[@]}"; do
        local full_path="$PROJECT_ROOT/$dir"
        if [ ! -d "$full_path" ]; then
            mkdir -p "$full_path"
            log_info "Created directory: $dir"
        fi
    done
}

# Set up environment file
setup_env_file() {
    log_info "Setting up environment configuration..."
    
    local env_file="$PROJECT_ROOT/config/.env"
    local env_example="$PROJECT_ROOT/config/env.example"
    
    if [ ! -f "$env_file" ]; then
        if [ -f "$env_example" ]; then
            cp "$env_example" "$env_file"
            log_warn "Created .env file from example. Please update it with your configuration."
        else
            log_error "env.example not found. Cannot create .env file."
            return 1
        fi
    else
        log_info ".env file already exists. Skipping creation."
    fi
}

# Set permissions
set_permissions() {
    log_info "Setting file permissions..."
    
    # Make scripts executable
    find "$PROJECT_ROOT/scripts" -type f -name "*.sh" -exec chmod +x {} \;
    
    # Set secure permissions for sensitive files
    if [ -f "$PROJECT_ROOT/config/.env" ]; then
        chmod 600 "$PROJECT_ROOT/config/.env"
    fi
    
    log_info "Permissions set."
}

# Validate Docker
validate_docker() {
    log_info "Validating Docker installation..."
    
    if ! docker info >/dev/null 2>&1; then
        log_error "Docker daemon is not running. Please start Docker and try again."
        return 1
    fi
    
    log_info "Docker daemon is running."
    return 0
}

# Main execution
main() {
    log_info "Starting Odoo DevOps project setup..."
    log_info "Project root: $PROJECT_ROOT"
    
    # Check prerequisites
    if ! check_prerequisites; then
        log_error "Prerequisites check failed. Please install missing dependencies."
        exit 1
    fi
    
    # Create directories
    create_directories
    
    # Setup environment file
    setup_env_file
    
    # Set permissions
    set_permissions
    
    # Validate Docker
    if ! validate_docker; then
        log_warn "Docker validation failed. You may need to start Docker daemon."
    fi
    
    log_info "Setup completed successfully!"
    log_info "Next steps:"
    log_info "1. Review and update config/.env with your configuration"
    log_info "2. Review the documentation in docs/phases/"
    log_info "3. Start with Phase 1 setup guide"
}

# Run main function
main "$@"
