#!/bin/bash
set -e

# Load env vars to get root credentials
if [ -f .env ]; then
    export $(grep -v '^#' .env | xargs)
elif [ -f ../.env ]; then
    export $(grep -v '^#' ../.env | xargs)
else
    echo "Error: .env file not found."
    exit 1
fi

ALIAS="local"
URL="${MINIO_SERVER_URL:-http://localhost:9000}"
STORAGE_USER="${MINIO_STORAGE_USER:-storage-client-user}"
STORAGE_PASS="${MINIO_STORAGE_PASSWORD:-StorageSecretKey123!}"
BUCKET="${MINIO_STORAGE_BUCKET:-velero-backups}"

POLICY_FILE="configs/policy.json"
if [ ! -f "$POLICY_FILE" ]; then
    POLICY_FILE="../configs/policy.json"
fi

echo ">>> Checking for mc (MinIO Client)..."
MC_BIN="./bin/mc"
mkdir -p ./bin
if ! command -v mc &> /dev/null && [ ! -f "$MC_BIN" ]; then
    echo "Installing mc locally in ./bin/mc..."
    curl http://dl.min.io/client/mc/release/linux-amd64/mc \
      -o "$MC_BIN"
    chmod +x "$MC_BIN"
fi

# Set alias to use the local binary if the system one isn't present
shopt -s expand_aliases
if ! command -v mc &> /dev/null; then
    alias mc="$MC_BIN"
fi

echo ">>> Configuring alias '$ALIAS'..."
mc alias set $ALIAS $URL $MINIO_ROOT_USER $MINIO_ROOT_PASSWORD --api S3v4

echo ">>> Creating bucket '$BUCKET'..."
if ! mc ls $ALIAS/$BUCKET >/dev/null 2>&1; then
    mc mb $ALIAS/$BUCKET
    echo "Bucket created."
else
    echo "Bucket already exists."
fi

echo ">>> Enabling versioning on '$BUCKET'..."
mc version enable $ALIAS/$BUCKET

echo ">>> Creating user '$STORAGE_USER'..."
if ! mc admin user info $ALIAS $STORAGE_USER >/dev/null 2>&1; then
    mc admin user add $ALIAS $STORAGE_USER $STORAGE_PASS
    echo "User created."
else
    echo "User already exists."
fi

echo ">>> Applying storage policy..."
if [ -f "$POLICY_FILE" ]; then
    # We update the policy resource to match the bucket in .env if it changed
    sed -i "s/velero-backups/$BUCKET/g" "$POLICY_FILE"

    mc admin policy create $ALIAS storage-policy "$POLICY_FILE"
    mc admin policy attach $ALIAS storage-policy --user $STORAGE_USER
    echo "Policy attached to user."
else
    echo "Error: policy.json not found! Checked: $POLICY_FILE"
    exit 1
fi

echo ">>> Setting lifecycle rule (expire > 60 days) on '$BUCKET'..."
cat > lifecycle.json <<EOF
{
    "Rules": [
        {
            "Expiration": {
                "Days": 60
            },
            "ID": "ExpireOldObjects",
            "Filter": {
                "Prefix": ""
            },
            "Status": "Enabled"
        }
    ]
}
EOF

mc ilm import $ALIAS/$BUCKET < lifecycle.json
rm lifecycle.json
echo "Lifecycle rule applied."

echo ">>> Configuration Complete!"
echo "---------------------------------------------------"
echo "MinIO Storage Access Info (Use this for your client):"
echo "  S3 URL: $URL"
echo "  Bucket: $BUCKET"
echo "  Access Key: $STORAGE_USER"
echo "  Secret Key: $STORAGE_PASS"
echo "  Region: minio"
echo "  Mode: HTTP (No SSL)"
echo "---------------------------------------------------"
