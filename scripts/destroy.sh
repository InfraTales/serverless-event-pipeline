#!/bin/bash

##
## Serverless Event Processing Pipeline - Destroy Script
##
## Originally created by Rahul Ladumor / InfraTales
## https://github.com/InfraTales/serverless-event-pipeline
## https://infratales.com
##

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default values
ENVIRONMENT="${ENVIRONMENT:-dev}"
REGION="${AWS_REGION:-us-east-1}"
FORCE="${FORCE:-false}"

echo -e "${RED}========================================${NC}"
echo -e "${RED}Serverless Event Pipeline Destruction${NC}"
echo -e "${RED}========================================${NC}"
echo ""
echo -e "Environment: ${YELLOW}${ENVIRONMENT}${NC}"
echo -e "Region: ${YELLOW}${REGION}${NC}"
echo ""

# Warning
echo -e "${RED}WARNING: This will destroy all infrastructure!${NC}"
echo -e "${RED}This action cannot be undone.${NC}"
echo ""

# Confirmation (unless forced)
if [ "$FORCE" != "true" ]; then
    echo -e "${YELLOW}Are you sure you want to continue? (yes/no)${NC}"
    read -r response
    if [ "$response" != "yes" ]; then
        echo -e "${GREEN}Destruction cancelled.${NC}"
        exit 0
    fi
    echo ""
fi

# Check AWS credentials
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}Error: AWS credentials not configured${NC}"
    exit 1
fi

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo -e "${YELLOW}Destroying infrastructure in account: ${ACCOUNT_ID}${NC}"
echo ""

# Get stack name
STACK_NAME="TapStack${ENVIRONMENT}res"

# Check if stack exists
if ! aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" &> /dev/null; then
    echo -e "${YELLOW}Stack ${STACK_NAME} not found. Nothing to destroy.${NC}"
    exit 0
fi

# Destroy CDK stack
echo -e "${YELLOW}Destroying CDK stack...${NC}"
echo -e "${YELLOW}This may take 5-10 minutes...${NC}"
echo ""

cdk destroy \
    --context environmentSuffix="${ENVIRONMENT}" \
    --force

echo ""
echo -e "${GREEN}✓${NC} Stack destroyed successfully"
echo ""

# Clean up local artifacts
echo -e "${YELLOW}Cleaning up local artifacts...${NC}"
rm -rf cdk.out
rm -rf cfn-outputs
echo -e "${GREEN}✓${NC} Local cleanup complete"
echo ""

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Destruction Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "All infrastructure has been removed."
echo -e "To redeploy:"
echo -e "  ${YELLOW}./scripts/deploy.sh${NC}"
echo ""
