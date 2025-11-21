#!/bin/bash

echo "Configuring EventGrid subscription for API Center"

# Load the azd environment variables
DIR=$(dirname "$(realpath "$0")")
"$DIR/load_azd_env.sh"

# Wait for the function to be fully deployed with retry logic
echo "Waiting for function 'apicenter-analyzer' to be available..."
MAX_RETRIES=30
RETRY_COUNT=0
RETRY_DELAY=10

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    functionID=$(az functionapp function show --name ${AZURE_FUNCTION_NAME} \
        --function-name apicenter-analyzer --resource-group ${RESOURCE_GROUP_NAME} \
        --query "id" --output tsv 2>/dev/null)
    
    if [ -n "$functionID" ]; then
        echo "Function found: $functionID"
        break
    fi
    
    RETRY_COUNT=$((RETRY_COUNT + 1))
    echo "Function not ready yet (attempt $RETRY_COUNT/$MAX_RETRIES). Waiting ${RETRY_DELAY}s..."
    sleep $RETRY_DELAY
done

if [ -z "$functionID" ]; then
    echo "ERROR: Function 'apicenter-analyzer' not found after $((MAX_RETRIES * RETRY_DELAY)) seconds"
    echo "Skipping EventGrid subscription creation. You can manually configure it later."
    exit 0
fi

echo "Creating EventGrid subscription..."
MSYS_NO_PATHCONV=1 az eventgrid event-subscription create --name on-api-definition-added-or-updated \
    --source-resource-id "${AZURE_API_CENTER_ID}" --endpoint "$functionID" \
    --endpoint-type azurefunction --included-event-types \
    Microsoft.ApiCenter.ApiDefinitionAdded Microsoft.ApiCenter.ApiDefinitionUpdated

echo "EventGrid subscription created successfully"

