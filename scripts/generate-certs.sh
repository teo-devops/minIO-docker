#!/bin/bash
set -e

# Directory where certs will be stored locally
CERTS_DIR="./certs"
if [[ "$PWD" == */scripts ]]; then
    CERTS_DIR="../certs"
fi
mkdir -p "$CERTS_DIR"

# IP Address for SAN
IP="192.168.52.229"

echo ">>> Generating self-signed certificate for IP: $IP"

cat > "$CERTS_DIR/openssl.conf" <<EOF
[req]
distinguished_name = req_distinguished_name
x509_extensions = v3_req
prompt = no

[req_distinguished_name]
C = US
ST = VA
L = Somewhere
O = MyOrg
OU = MyUnit
CN = $IP

[v3_req]
subjectAltName = @alt_names

[alt_names]
IP.1 = $IP
EOF

openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
    -keyout "$CERTS_DIR/private.key" \
    -out "$CERTS_DIR/public.crt" \
    -config "$CERTS_DIR/openssl.conf"

chmod 600 "$CERTS_DIR/private.key"
chmod 644 "$CERTS_DIR/public.crt"
rm "$CERTS_DIR/openssl.conf"

# Copy to the actual mount point if it exists (for local testing vs VM deployment)
# In production, the Makefile assumes we are on the VM or these are synced.
# The docker-compose mounts from /data/minio/certs, so we should copy them there if we are on the VM.
# But for safety, the script just generates them locally.
# The user might need to move them.
# BETTER: Use the path defined in setup-disk.sh if available.
TARGET_DIR="/data/minio/certs"
if [ -d "$TARGET_DIR" ]; then
    echo ">>> Copying certs to $TARGET_DIR..."
    cp "$CERTS_DIR/private.key" "$TARGET_DIR/"
    cp "$CERTS_DIR/public.crt" "$TARGET_DIR/"
    chown 1000:1000 "$TARGET_DIR/private.key" "$TARGET_DIR/public.crt"
    chmod 600 "$TARGET_DIR/private.key"
    chmod 644 "$TARGET_DIR/public.crt"
else
    echo ">>> Warning: Target directory $TARGET_DIR does not exist."
    echo "    Manually copy ./certs/* to your mounted disk directory."
fi

echo ">>> Certificate generation complete."
ls -l "$CERTS_DIR"
