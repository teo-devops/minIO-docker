#!/bin/bash
set -e

echo ">>> Applying OS Hardening and Tuning for MinIO/Velero..."

# 1. Aumentar límites de archivos abiertos (crucial para MinIO)
cat <<EOF | sudo tee /etc/security/limits.d/99-minio.conf
*               soft    nofile          65535
*               hard    nofile          65535
root            soft    nofile          65535
root            hard    nofile          65535
EOF

# 2. Tuning del Kernel para Red y Sistema de Archivos
cat <<EOF | sudo tee /etc/sysctl.d/99-minio-tuning.conf
# Aumentar el tamaño de la cola de conexiones
net.core.somaxconn = 1024
# Optimizar el stack TCP para transferencias rápidas
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_keepalive_time = 300
net.ipv4.tcp_max_syn_backlog = 2048
# Aumentar límites de archivos del sistema
fs.file-max = 2097152
# Mejorar el manejo de memoria para I/O
vm.dirty_ratio = 10
vm.dirty_background_ratio = 5
EOF

# Aplicar cambios de sysctl
sudo sysctl --system

echo ">>> OS Hardening complete. (Note: ulimit changes might require a logout/login or reboot)"
