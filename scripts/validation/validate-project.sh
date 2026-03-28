#!/bin/bash

# Project validation script
# Validates all configurations and project structure

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Counters
ERRORS=0
WARNINGS=0

log_info() {
    echo -e "${GREEN}[OK]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
    WARNINGS=$((WARNINGS + 1))
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
    ERRORS=$((ERRORS + 1))
}

# Check file exists
check_file() {
    if [ -f "$1" ]; then
        log_info "File exists: $1"
        return 0
    else
        log_error "File missing: $1"
        return 1
    fi
}

# Check directory exists
check_dir() {
    if [ -d "$1" ]; then
        log_info "Directory exists: $1"
        return 0
    else
        log_error "Directory missing: $1"
        return 1
    fi
}

# Validate project structure
validate_structure() {
    echo "Validating project structure..."
    
    local dirs=(
        "docs/phases"
        "docs/architecture"
        "docs/guides"
        "docker/odoo"
        "docker/nginx"
        "docker/postgres"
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
        "monitoring/grafana"
        "security/ssl"
        "config"
    )
    
    for dir in "${dirs[@]}"; do
        check_dir "$PROJECT_ROOT/$dir"
    done
}

# Validate configuration files
validate_config() {
    echo "Validating configuration files..."
    
    check_file "$PROJECT_ROOT/config/env.example"
    check_file "$PROJECT_ROOT/docker-compose.yml"
    check_file "$PROJECT_ROOT/README.md"
    
    if [ -f "$PROJECT_ROOT/config/.env" ]; then
        log_info "Environment file exists: config/.env"
        
        # Check for default values
        if grep -q "changeme" "$PROJECT_ROOT/config/.env"; then
            log_warn "Environment file contains default 'changeme' values"
        fi
    else
        log_warn "Environment file not found: config/.env (expected for deployment)"
    fi
}

# Validate Docker files
validate_docker() {
    echo "Validating Docker configurations..."
    
    check_file "$PROJECT_ROOT/docker/odoo/Dockerfile"
    check_file "$PROJECT_ROOT/docker/nginx/nginx.conf"
    check_file "$PROJECT_ROOT/docker/postgres/init.sql"
    
    # Validate docker-compose syntax
    if command -v docker-compose &> /dev/null || docker compose version &> /dev/null; then
        if docker compose -f "$PROJECT_ROOT/docker-compose.yml" config &> /dev/null; then
            log_info "docker-compose.yml syntax is valid"
        else
            log_error "docker-compose.yml has syntax errors"
        fi
    else
        log_warn "Docker Compose not available, skipping syntax check"
    fi
}

# Validate Ansible
validate_ansible() {
    echo "Validating Ansible configurations..."
    
    check_file "$PROJECT_ROOT/ansible/playbooks/site.yml"
    check_dir "$PROJECT_ROOT/ansible/roles/common"
    check_dir "$PROJECT_ROOT/ansible/roles/docker"
    check_dir "$PROJECT_ROOT/ansible/roles/firewall"
    check_dir "$PROJECT_ROOT/ansible/roles/security"
    
    if command -v ansible-playbook &> /dev/null; then
        if ansible-playbook --syntax-check "$PROJECT_ROOT/ansible/playbooks/site.yml" &> /dev/null; then
            log_info "Ansible playbook syntax is valid"
        else
            log_error "Ansible playbook has syntax errors"
        fi
    else
        log_warn "Ansible not available, skipping syntax check"
    fi
}

# Validate scripts
validate_scripts() {
    echo "Validating scripts..."
    
    local scripts=(
        "scripts/setup.sh"
        "scripts/deployment/deploy.sh"
        "scripts/backup/backup-database.sh"
        "scripts/backup/backup-filestore.sh"
        "scripts/backup/backup-all.sh"
    )
    
    for script in "${scripts[@]}"; do
        if check_file "$PROJECT_ROOT/$script"; then
            if [ -x "$PROJECT_ROOT/$script" ]; then
                log_info "Script is executable: $script"
            else
                log_warn "Script is not executable: $script"
            fi
        fi
    done
}

# Validate documentation
validate_docs() {
    echo "Validating documentation..."
    
    check_file "$PROJECT_ROOT/docs/README.md"
    check_file "$PROJECT_ROOT/docs/guides/quick-start.md"
    check_file "$PROJECT_ROOT/docs/phases/phase1-setup.md"
    check_file "$PROJECT_ROOT/docs/phases/phase2-infrastructure.md"
    check_file "$PROJECT_ROOT/docs/phases/phase3-cicd.md"
    check_file "$PROJECT_ROOT/docs/phases/phase4-monitoring.md"
    check_file "$PROJECT_ROOT/docs/phases/phase5-security.md"
    check_file "$PROJECT_ROOT/docs/phases/phase6-deployment.md"
    check_file "$PROJECT_ROOT/docs/architecture/overview.md"
    check_file "$PROJECT_ROOT/docs/architecture/requirements.md"
}

# Main validation
main() {
    echo "Starting project validation..."
    echo "Project root: $PROJECT_ROOT"
    echo ""
    
    validate_structure
    echo ""
    validate_config
    echo ""
    validate_docker
    echo ""
    validate_ansible
    echo ""
    validate_scripts
    echo ""
    validate_docs
    echo ""
    
    # Summary
    echo "Validation Summary:"
    echo "  Errors: $ERRORS"
    echo "  Warnings: $WARNINGS"
    echo ""
    
    if [ $ERRORS -eq 0 ]; then
        if [ $WARNINGS -eq 0 ]; then
            echo -e "${GREEN}Project validation passed!${NC}"
            return 0
        else
            echo -e "${YELLOW}Project validation passed with warnings.${NC}"
            return 0
        fi
    else
        echo -e "${RED}Project validation failed with $ERRORS error(s).${NC}"
        return 1
    fi
}

# Run validation
main "$@"
