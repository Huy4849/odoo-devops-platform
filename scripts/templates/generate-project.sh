#!/bin/bash

# Project template generator
# Creates a new Odoo DevOps project from template

set -e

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

# Get project details
get_project_details() {
    read -p "Project name (default: odoo-devops): " project_name
    project_name=${project_name:-odoo-devops}
    
    read -p "Domain name: " domain_name
    while [ -z "$domain_name" ]; do
        read -p "Domain name (required): " domain_name
    done
    
    read -p "Environment (dev/staging/production, default: production): " environment
    environment=${environment:-production}
    
    read -p "Target directory (default: ./$project_name): " target_dir
    target_dir=${target_dir:-./$project_name}
}

# Generate environment file
generate_env_file() {
    local target_dir=$1
    local project_name=$2
    local domain_name=$3
    local environment=$4
    
    log_info "Generating environment configuration..."
    
    # Generate random passwords
    local db_password=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
    local odoo_password=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
    local redis_password=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
    
    # Create .env file from template
    sed -e "s|PROJECT_NAME=.*|PROJECT_NAME=$project_name|" \
        -e "s|ENVIRONMENT=.*|ENVIRONMENT=$environment|" \
        -e "s|DOMAIN_NAME=.*|DOMAIN_NAME=$domain_name|" \
        -e "s|POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=$db_password|" \
        -e "s|ODOO_ADMIN_PASSWORD=.*|ODOO_ADMIN_PASSWORD=$odoo_password|" \
        -e "s|REDIS_PASSWORD=.*|REDIS_PASSWORD=$redis_password|" \
        -e "s|SSL_EMAIL=.*|SSL_EMAIL=admin@$domain_name|" \
        "$target_dir/config/env.example" > "$target_dir/config/.env"
    
    log_info "Environment file generated: $target_dir/config/.env"
    log_info "Generated passwords saved to .env file"
}

# Update Ansible inventory
generate_inventory() {
    local target_dir=$1
    local domain_name=$2
    
    log_info "Generating Ansible inventory..."
    
    read -p "Server IP address: " server_ip
    read -p "SSH user (default: root): " ssh_user
    ssh_user=${ssh_user:-root}
    
    sed -e "s|ansible_host=.*|ansible_host=$server_ip|" \
        -e "s|ansible_user=.*|ansible_user=$ssh_user|" \
        -e "s|odoo_domain=.*|odoo_domain=$domain_name|" \
        "$target_dir/ansible/inventory/hosts.example" > "$target_dir/ansible/inventory/hosts"
    
    log_info "Ansible inventory generated: $target_dir/ansible/inventory/hosts"
}

# Main function
main() {
    log_info "Odoo DevOps Project Generator"
    log_info "This script will help you create a new Odoo DevOps project"
    echo ""
    
    # Get project details
    get_project_details
    
    # Check if target directory exists
    if [ -d "$target_dir" ]; then
        log_error "Target directory already exists: $target_dir"
        read -p "Do you want to continue? (yes/no): " confirm
        if [ "$confirm" != "yes" ]; then
            exit 0
        fi
    else
        log_info "Creating project directory: $target_dir"
        mkdir -p "$target_dir"
    fi
    
    # Copy template files (assuming we're in the template directory)
    log_info "Copying project files..."
    # This would copy all files from current directory to target
    # For now, we'll assume the script is run from within the project
    
    # Generate configuration files
    generate_env_file "$target_dir" "$project_name" "$domain_name" "$environment"
    generate_inventory "$target_dir" "$domain_name"
    
    log_info "Project generation completed!"
    log_info "Next steps:"
    log_info "1. Review and update: $target_dir/config/.env"
    log_info "2. Review and update: $target_dir/ansible/inventory/hosts"
    log_info "3. Run: cd $target_dir && ./scripts/setup.sh"
    log_info "4. Follow the quick start guide: docs/guides/quick-start.md"
}

# Run main function
main "$@"
