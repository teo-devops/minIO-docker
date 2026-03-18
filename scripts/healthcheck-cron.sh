#!/bin/bash
# Add to crontab: */5 * * * * /path/to/healthcheck-cron.sh >> /var/log/minio-health.log 2>&1

URL="http://192.168.52.229:9000/minio/health/live"
CONTAINER_NAME="minio"

# Check health
if ! curl -k --fail --silent "$URL" > /dev/null; then
    echo "$(date): MinIO is UNHEALTHY. Restarting..."
    docker restart "$CONTAINER_NAME"
    
    # Wait and check again
    sleep 20
    if curl -k --fail --silent "$URL" > /dev/null; then
        echo "$(date): MinIO recovered successfully."
    else
        echo "$(date): CRITICAL: MinIO restart failed to recover service."
    fi
else
    # echo "$(date): Healthy." # Uncomment for verbose logging
    :
fi
