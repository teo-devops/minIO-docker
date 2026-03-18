#!/bin/bash
# Add to crontab: 0 * * * * /path/to/disk-alert.sh >> /var/log/minio-disk.log 2>&1

MOUNT_POINT="/data/minio"
THRESHOLD=80

USAGE=$(df -h "$MOUNT_POINT" | awk 'NR==2 {print $5}' | sed 's/%//')

if [ "$USAGE" -gt "$THRESHOLD" ]; then
    echo "$(date): WARNING: Disk usage on $MOUNT_POINT is at ${USAGE}% (Threshold: ${THRESHOLD}%)"
    # Example: send email
    # echo "Disk usage warning: ${USAGE}%" | mail -s "MinIO Disk Alert" admin@example.com
fi
