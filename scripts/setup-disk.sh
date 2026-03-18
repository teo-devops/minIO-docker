#!/bin/bash
set -e

DISK="/dev/sdb"
MOUNT_POINT="/data/minio"
DATA_DIR="$MOUNT_POINT/data"
CERTS_DIR="$MOUNT_POINT/certs"

echo ">>> Checking for dedicated disk $DISK..."

if ! lsblk $DISK > /dev/null 2>&1; then
    echo "!!! Warning: Disk $DISK not found. Proceeding in 'Directory Mode' on root partition."
    echo "Creating directory structure in $MOUNT_POINT..."
    sudo mkdir -p "$MOUNT_POINT"
else
    # Si el disco existe, procedemos con el montaje original
    if grep -qs "$MOUNT_POINT" /proc/mounts; then
        echo "Disk is already mounted at $MOUNT_POINT."
    else
        if ! sudo blkid $DISK | grep -q "TYPE=\"xfs\""; then
            echo "Formatting $DISK with XFS..."
            sudo mkfs.xfs -f $DISK
        fi
        sudo mkdir -p $MOUNT_POINT
        UUID=$(sudo blkid -s UUID -o value $DISK)
        if ! grep -q "$UUID" /etc/fstab; then
            echo "Adding entry to /etc/fstab..."
            echo "UUID=$UUID $MOUNT_POINT xfs defaults,noatime 0 2" | sudo tee -a /etc/fstab
        fi
        sudo mount -a
    fi
fi

echo ">>> Setting up directories and permissions..."
sudo mkdir -p "$DATA_DIR"
sudo mkdir -p "$CERTS_DIR"

echo "Setting ownership to 1000:1000..."
sudo chown -R 1000:1000 "$MOUNT_POINT"
sudo chmod 700 "$DATA_DIR"
sudo chmod 700 "$CERTS_DIR"

echo ">>> Disk/Directory setup complete."
ls -ld "$MOUNT_POINT"
