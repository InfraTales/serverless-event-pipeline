#!/bin/bash

##
## Serverless Event Processing Pipeline - Deployment Script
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
SKIP_TESTS="${SKIP_TESTS:-false}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Serverless Event Pipeline Deployment${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "Environment: ${YELLOW}${ENVIRONMENT}${NC}"
echo -e "Region: ${YELLOW}${REGION}${NC}"
echo ""

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"

if ! command -v node &> /dev/null; then
    echo -e "${RED}Error: Node.js is not installed${NC}"
    exit 1
fi

if ! command -v npm &> /dev/null; then
    echo -e "${RED}Error: npm is not installed${NC}"
    exit 1
fi

if ! command -v aws &> /dev/null; then
    echo -e "${RED}Error: AWS CLI is not installed${NC}"
    exit 1
fi

# Check AWS credentials
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}Error: AWS credentials not configured${NC}"
    exit 1
fi

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo -e "${GREEN}✓${NC} AWS Account: ${ACCOUNT_ID}"
echo -e "${GREEN}✓${NC} Prerequisites OK"
echo ""

# Install dependencies
echo -e "${YELLOW}Installing dependencies...${NC}"
npm install
echo -e "${GREEN}✓${NC} Dependencies installed"
echo ""

# Build project
echo -e "${YELLOW}Building project...${NC}"
npm run build
echo -e "${GREEN}✓${NC} Build complete"
echo ""

# Run tests (unless skipped)
if [ "$SKIP_TESTS" != "true" ]; then
    echo -e "${YELLOW}Running unit tests...${NC}"
    npm run test:unit
    echo -e "${GREEN}✓${NC} Tests passed"
    echo ""
fi

# Synthesize CDK
echo -e "${YELLOW}Synthesizing CloudFormation templates...${NC}"
npm run synth -- --context environmentSuffix="${ENVIRONMENT}"
echo -e "${GREEN}✓${NC} Synthesis complete"
echo ""

# Deploy
echo -e "${YELLOW}Deploying to AWS...${NC}"
echo -e "${YELLOW}This may take 10-15 minutes...${NC}"
echo ""

cdk deploy \
    --context environmentSuffix="${ENVIRONMENT}" \
    --require-approval never \
    --outputs-file cfn-outputs/outputs.json

echo ""
echo -e "${GREEN}✓${NC} Deployment complete!"
echo ""

# Extract outputs
if [ -f "cfn-outputs/outputs.json" ]; then
    echo -e "${GREEN}Stack Outputs:${NC}"
    echo ""

    # Create flat outputs file for integration tests
    mkdir -p cfn-outputs
    cat cfn-outputs/outputs.json | jq -r 'to_entries[0].value' > cfn-outputs/flat-outputs.json

    # Display key outputs
    if command -v jq &> /dev/null; then
        HTTP_API_URL=$(cat cfn-outputs/flat-outputs.json | jq -r '.HttpApiUrl // empty')
        TABLE_NAME=$(cat cfn-outputs/flat-outputs.json | jq -r '.EventsTableName // empty')
        BUS_NAME=$(cat cfn-outputs/flat-outputs.json | jq -r '.EventBusName // empty')

        if [ -n "$HTTP_API_URL" ]; then
            echo -e "  API Endpoint: ${YELLOW}${HTTP_API_URL}${NC}"
        fi
        if [ -n "$TABLE_NAME" ]; then
            echo -e "  DynamoDB Table: ${YELLOW}${TABLE_NAME}${NC}"
        fi
        if [ -n "$BUS_NAME" ]; then
            echo -e "  Event Bus: ${YELLOW}${BUS_NAME}${NC}"
        fi
    fi
    echo ""
fi

# Run integration tests (optional)
if [ "$SKIP_TESTS" != "true" ] && [ -f "cfn-outputs/flat-outputs.json" ]; then
    echo -e "${YELLOW}Running integration tests...${NC}"
    if npm run test:integration; then
        echo -e "${GREEN}✓${NC} Integration tests passed"
    else
        echo -e "${YELLOW}⚠${NC}  Some integration tests failed (non-blocking)"
    fi
    echo ""
fi

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "Next steps:"
echo -e "  1. Test the API endpoint"
echo -e "  2. Monitor CloudWatch dashboard"
echo -e "  3. Check EventBridge rules"
echo -e "  4. Review Step Functions state machine"
echo ""
echo -e "To destroy the stack:"
echo -e "  ${YELLOW}./scripts/destroy.sh${NC}"
echo ""
