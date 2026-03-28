# Odoo Dockerfile
# Based on official Odoo image with customizations

FROM odoo:16.0

# Set environment variables
ENV ODOO_RC=/etc/odoo/odoo.conf

# Install additional system dependencies if needed
USER root

# Install any additional Python packages
RUN pip3 install --no-cache-dir \
    psycopg2-binary \
    python-dateutil \
    pytz

# Create directory for custom addons
RUN mkdir -p /mnt/extra-addons && \
    chown -R odoo:odoo /mnt/extra-addons

# Copy custom configuration if needed
# COPY config/odoo.conf /etc/odoo/odoo.conf

# Switch back to odoo user
USER odoo

# Expose Odoo port
EXPOSE 8069

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8069/web/health || exit 1

# Default command
CMD ["odoo"]
