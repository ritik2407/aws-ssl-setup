#!/bin/bash
set -e

# Ensure the script is run with root privileges (required for /var)
if [[ $EUID -ne 0 ]]; then
   echo "Error: Please run this script with sudo or as root."
   exit 1
fi

# 1. Ask for folder name and create directory
read -p "Enter the folder name (e.g., example.com): " FOLDER_NAME

if [[ -z "$FOLDER_NAME" ]]; then
    echo "Error: Folder name cannot be empty."
    exit 1
fi

TARGET_DIR="/var/ssl-certificates/$FOLDER_NAME"
mkdir -p "$TARGET_DIR"
echo "Directory ready: $TARGET_DIR"

# Ensure newly created files aren't world-readable during creation
umask 077

# 2. Get cert.pem content
echo ""
echo "Paste the content for cert.pem, then press Enter and Ctrl+D:"
cat > "$TARGET_DIR/cert.pem"

# Get chain.pem content
echo ""
echo "Paste the content for chain.pem, then press Enter and Ctrl+D:"
cat > "$TARGET_DIR/chain.pem"

# Combine cert.pem and chain.pem into fullchain.pem
cat "$TARGET_DIR/cert.pem" "$TARGET_DIR/chain.pem" > "$TARGET_DIR/fullchain.pem"
echo "Created fullchain.pem."

# Get encrypted privkey.pem content into a temporary file
TMP_KEY=$(mktemp)
trap 'rm -f "$TMP_KEY"' EXIT

echo ""
echo "Paste the ENCRYPTED content for privkey.pem, then press Enter and Ctrl+D:"
cat > "$TMP_KEY"

# Decrypt the private key (OpenSSL will prompt for the passphrase)
echo ""
echo "Decrypting privkey.pem..."
if openssl pkey -in "$TMP_KEY" -out "$TARGET_DIR/privkey.pem"; then
    echo "Private key decrypted successfully."
else
    echo "Error: Failed to decrypt privkey.pem. Check your key format or passphrase."
    rm -f "$TARGET_DIR/privkey.pem"
    exit 1
fi

# 3. Set chmod 600 on all four files
chmod 600 "$TARGET_DIR/cert.pem" "$TARGET_DIR/chain.pem" "$TARGET_DIR/fullchain.pem" "$TARGET_DIR/privkey.pem"

echo ""
echo "Done! Files created with 600 permissions:"
ls -l "$TARGET_DIR"
