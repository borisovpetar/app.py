#!/usr/bin/env bash
# CS2 - The Knowledge Hub
# LO3: Azure CLI database deployment automation
# Checks for the existing PostgreSQL database before attempting to create it.

set -euo pipefail

# 1. Existing CS2 Azure resources
SUBSCRIPTION="Azure for Students"
RESOURCE_GROUP="RG-CS2-Network"
SERVER_NAME="psql-cs2-knowledgehub"
DATABASE_NAME="monitoring"

# 2. Verify Azure CLI is available and the user is signed in
if ! command -v az >/dev/null 2>&1; then
    echo "Error: Azure CLI is not installed. Use Azure Cloud Shell or install Azure CLI."
    exit 1
fi

if ! az account show --output none >/dev/null 2>&1; then
    echo "Error: You are not signed in to Azure. Run: az login"
    exit 1
fi

# 3. Select the subscription and confirm the existing server is accessible
echo "Selecting subscription: $SUBSCRIPTION"
az account set --subscription "$SUBSCRIPTION"

echo "Checking server: $SERVER_NAME"
az postgres flexible-server show \
    --resource-group "$RESOURCE_GROUP" \
    --name "$SERVER_NAME" \
    --output none

# 4. Check whether the database already exists
# The query returns 'monitoring' if it exists, or an empty result if not.
echo "Checking for database: $DATABASE_NAME"
EXISTING_DATABASE=$(az postgres flexible-server db list \
    --resource-group "$RESOURCE_GROUP" \
    --server-name "$SERVER_NAME" \
    --query "[?name=='${DATABASE_NAME}'].name | [0]" \
    --output tsv)

if [[ "$EXISTING_DATABASE" == "$DATABASE_NAME" ]]; then
    echo "Database '$DATABASE_NAME' already exists. Skipping creation."
else
    echo "Database '$DATABASE_NAME' does not exist. Creating it..."
    az postgres flexible-server db create \
        --resource-group "$RESOURCE_GROUP" \
        --server-name "$SERVER_NAME" \
        --database-name "$DATABASE_NAME" \
        --output none
    echo "Database '$DATABASE_NAME' created."
fi

# 5. Verify the result by listing the databases on the server
echo "Databases on $SERVER_NAME:"
az postgres flexible-server db list \
    --resource-group "$RESOURCE_GROUP" \
    --server-name "$SERVER_NAME" \
    --output table

echo "Deployment check complete."
