# ===================================
# Stage 1: Build Stage
# ===================================
# Using official PHP image with Apache as base
# This stage is used to prepare the application files
FROM php:8.2-apache AS builder

# Set working directory
WORKDIR /var/www/html

# Copy application files
# Using a separate COPY for better layer caching
COPY index.php .

# ===================================
# Stage 2: Production Stage
# ===================================
FROM php:8.2-apache AS production

# Metadata labels following OCI standards
LABEL maintainer="devops@example.com" \
      version="1.0.0" \
      description="PHP application for DevOps challenge" \
      org.opencontainers.image.source="https://github.com/dantedashkov/desafio-devops-leo"

# Install security updates and clean up in a single layer to reduce image size
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Configure Apache for better security and performance
RUN a2enmod rewrite headers && \
    # Disable unnecessary Apache modules for security
    a2dismod autoindex -f && \
    # Configure ServerTokens to minimize information disclosure
    echo "ServerTokens Prod" >> /etc/apache2/conf-available/security.conf && \
    echo "ServerSignature Off" >> /etc/apache2/conf-available/security.conf

# Configure PHP for production
# Disable expose_php to hide PHP version in headers
# Set memory limit and other security settings
RUN { \
    echo 'expose_php = Off'; \
    echo 'display_errors = Off'; \
    echo 'log_errors = On'; \
    echo 'error_log = /dev/stderr'; \
    echo 'memory_limit = 128M'; \
    echo 'max_execution_time = 30'; \
    echo 'upload_max_filesize = 2M'; \
    echo 'post_max_size = 8M'; \
    } > /usr/local/etc/php/conf.d/production.ini

# Create a non-root user to run the application
# This is a security best practice to minimize potential damage if compromised
RUN groupadd -r appuser && \
    useradd -r -g appuser -u 1000 -s /sbin/nologin -c "Application User" appuser

# Set working directory
WORKDIR /var/www/html

# Copy application files from builder stage
COPY --from=builder --chown=appuser:appuser /var/www/html ./

# Change ownership of Apache directories to the non-root user
# This allows Apache to run as non-root user
RUN chown -R appuser:appuser /var/www/html /var/log/apache2 /var/run/apache2

# Update Apache configuration to run as non-root user
RUN sed -i 's/User www-data/User appuser/' /etc/apache2/apache2.conf && \
    sed -i 's/Group www-data/Group appuser/' /etc/apache2/apache2.conf

# Switch to non-root user
USER appuser

# Expose port 80
# Note: When running as non-root, you might need to use a port > 1024
# For this example, we're keeping port 80 and handling it at the container runtime level
EXPOSE 80

# Health check to ensure the application is running correctly
# This is important for container orchestration platforms like Kubernetes
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost/ || exit 1

# Set environment variables
ENV APP_ENV=production \
    APP_VERSION=1.0.0

# Start Apache in foreground mode
CMD ["apache2-foreground"]
