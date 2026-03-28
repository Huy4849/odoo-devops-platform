#!/bin/bash

# Let's Encrypt SSL certificate setup script
# This script sets up SSL certificates using Let's Encrypt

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

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if certbot is installed
check_certbot() {
    if ! command -v certbot &> /dev/null; then
        log_error "Certbot is not installed"
        log_info "Install certbot with: sudo apt-get install certbot"
        return 1
    fi
    return 0
}

# Obtain certificate
obtain_certificate() {
    local domain=${DOMAIN_NAME:-}
    local email=${SSL_EMAIL:-admin@example.com}
    
    if [ -z "$domain" ] || [ "$domain" = "odoo.example.com" ]; then
        log_error "DOMAIN_NAME is not configured in .env file"
        return 1
    fi
    
    log_info "Obtaining SSL certificate for domain: $domain"
    log_info "Email: $email"
    
    # Stop nginx temporarily for standalone mode
    docker compose -f "$PROJECT_ROOT/docker-compose.yml" stop nginx || true
    
    # Obtain certificate
    certbot certonly --standalone \
        --non-interactive \
        --agree-tos \
        --email "$email" \
        -d "$domain" \
        --preferred-challenges http
    
    # Copy certificates to project directory
    local ssl_dir="$PROJECT_ROOT/security/ssl"
    mkdir -p "$ssl_dir"
    
    cp "/etc/letsencrypt/live/$domain/fullchain.pem" "$ssl_dir/fullchain.pem"
    cp "/etc/letsencrypt/live/$domain/privkey.pem" "$ssl_dir/privkey.pem"
    
    # Set permissions
    chmod 644 "$ssl_dir/fullchain.pem"
    chmod 600 "$ssl_dir/privkey.pem"
    
    log_info "Certificates copied to $ssl_dir"
    
    # Restart nginx
    docker compose -f "$PROJECT_ROOT/docker-compose.yml" start nginx || true
    
    log_info "SSL certificate setup completed"
}

# Setup auto-renewal
setup_renewal() {
    log_info "Setting up certificate auto-renewal..."
    
    # Create renewal script
    local renewal_script="/etc/cron.monthly/odoo-ssl-renewal"
    cat > "$renewal_script" << 'EOF'
#!/bin/bash
certbot renew --quiet --deploy-hook "docker compose -f /opt/odoo/docker-compose.yml restart nginx"
EOF
    
    chmod +x "$renewal_script"
    
    log_info "Auto-renewal configured"
}

# Main function
main() {
    log_info "Starting Let's Encrypt SSL setup..."
    
    if ! check_certbot; then
        exit 1
    fi
    
    if obtain_certificate; then
        setup_renewal
        log_info "SSL setup completed successfully"
    else
        log_error "SSL setup failed"
        exit 1
    fi
}

# Run main function
main "$@"
