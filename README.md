# Serverless Event Processing Pipeline

A production-ready, high-performance serverless event processing pipeline for financial market data. Built with AWS CDK, this infrastructure handles millions of events per day with sub-second latency while maintaining strict data consistency, auditability, and resilience.

**Originally created by Rahul Ladumor / InfraTales**
- GitHub: https://github.com/InfraTales/serverless-event-pipeline
- Website: https://infratales.com

## What This Is

This is real infrastructure for processing high-volume event streams. Not a toy example. It's designed for financial analytics firms processing real-time market data feeds (trades, quotes, order books) with strict requirements for:

- Sub-second latency for event processing
- Strong data consistency and ordering
- Full audit trail and replay capability
- Fault tolerance and automatic recovery
- Multi-region disaster recovery

The system uses serverless technologies to scale automatically while minimizing operational overhead and cost.

## Architecture Overview

```
┌─────────────┐
│   Client    │
│ Application │
└──────┬──────┘
       │ HTTPS (JWT Auth)
       ▼
┌─────────────────┐
│  API Gateway    │◄─── WAFv2 (Optional)
│   HTTP API      │
└─────────┬───────┘
          │
          ▼
┌──────────────────┐        ┌───────────────┐
│ Lambda Functions │───────▶│  EventBridge  │
│   (Ingestion)    │        │   Custom Bus  │
└──────────────────┘        └───────┬───────┘
                                    │
                            ┌───────┴────────┐
                            │                │
                            ▼                ▼
                    ┌──────────────┐  ┌──────────┐
                    │ Step Funct   │  │ Archive  │
                    │ State Machine│  │ (Replay) │
                    └───────┬──────┘  └──────────┘
                            │
              ┌─────────────┴─────────────┐
              │                           │
              ▼                           ▼
    ┌─────────────────┐        ┌─────────────────┐
    │    Validation   │        │   Enrichment    │
    │     Lambda      │        │     Lambda      │
    └─────────────────┘        └─────────────────┘
              │                           │
              └─────────────┬─────────────┘
                            ▼
                   ┌─────────────────┐
                   │    Storage      │
                   │     Lambda      │
                   └────────┬────────┘
                            │
                            ▼
                   ┌─────────────────┐
                   │   DynamoDB      │
                   │ Global Table    │
                   │  (Single-Table) │
                   └─────────────────┘
                            │
                            ▼
                   ┌─────────────────┐
                   │  Cross-Region   │
                   │   Replication   │
                   └─────────────────┘
```

### Key Components

1. **API Gateway HTTP API**: JWT-authenticated endpoint for event ingestion
2. **Lambda Functions** (ARM64): Ingestion, validation, enrichment, storage, compensation
3. **EventBridge**: Custom event bus with content-based routing and archive/replay
4. **Step Functions**: Orchestrates multi-step processing with parallel execution and error handling
5. **DynamoDB Global Tables**: Single-table design with GSIs for time-series queries
6. **VPC with NAT Gateway**: Secure networking with VPC endpoints for cost optimization
7. **CloudWatch**: Comprehensive monitoring, dashboards, and alarms
8. **SNS**: Alert notifications for critical failures
9. **S3**: Audit logging with lifecycle policies

## Features

### Event Processing
- **High Throughput**: Parallel Lambda execution with ARM64 Graviton2 processors
- **Content-Based Routing**: EventBridge rules filter and route events dynamically
- **Event Replay**: Archive maintains 30-day history for disaster recovery
- **Compensation Logic**: Automatic rollback on failure

### Data Storage
- **Single-Table Design**: Efficient data modeling with composite keys
- **Global Secondary Indexes**: Time-series and analytical queries
- **Point-in-Time Recovery**: Continuous backups
- **Cross-Region Replication**: Automatic failover capability

### Observability
- **Distributed Tracing**: AWS X-Ray for end-to-end visibility
- **CloudWatch Dashboards**: Real-time metrics for throughput and latency
- **Automated Alarms**: SNS notifications for Lambda errors, DLQ depth, Step Functions failures, API 5xx errors

### Security
- **VPC Deployment**: Lambda functions in private subnets
- **VPC Endpoints**: Reduce NAT costs and improve security
- **JWT Authentication**: Token-based API access
- **Encryption**: At rest (DynamoDB, S3) and in transit (TLS 1.2+)
- **Least Privilege IAM**: Minimal permissions for all resources

## Cost Estimate

Based on typical financial analytics workload (1M events/day):

### Monthly Cost (USD)

| Service | Usage | Cost |
|---------|-------|------|
| Lambda (ARM64) | 5M invocations, 512MB avg, 500ms avg | $25 |
| DynamoDB | On-demand, 10GB storage, 1M WCU, 2M RCU | $65 |
| API Gateway HTTP | 1M requests | $1 |
| EventBridge | 1M custom events | $1 |
| Step Functions | 100K state transitions | $2.50 |
| NAT Gateway | 1 NAT, 100GB data | $45 + $9 = $54 |
| VPC Endpoints | 6 endpoints | $13 |
| S3 | 10GB storage, lifecycle transitions | $2 |
| CloudWatch | Logs (5GB), alarms (10) | $5 |
| SNS | 1K notifications | $0.50 |
| Data Transfer | Minimal (VPC endpoints used) | $5 |

**Total: ~$174/month (USD)**

**Total: ~₹14,500/month (INR)** (at 1 USD = 83 INR)

### Cost Optimization Tips

1. **VPC Endpoints**: Reduce NAT Gateway data transfer costs by 60-70%
2. **ARM64 Lambda**: 20% cheaper than x86 with better performance
3. **On-Demand DynamoDB**: No upfront capacity planning, pay only for usage
4. **Log Retention**: 7-day retention reduces CloudWatch Logs costs
5. **Lifecycle Policies**: S3 transitions to Glacier after 180 days

See [docs/COST_ANALYSIS.md](docs/COST_ANALYSIS.md) for detailed breakdown.

## Quick Start

### Prerequisites

- Node.js 18+
- AWS CDK 2.100+
- AWS CLI configured
- AWS account with appropriate permissions

### Deploy

```bash
# Clone the repository
git clone https://github.com/InfraTales/serverless-event-pipeline.git
cd serverless-event-pipeline

# Install dependencies
npm install

# Deploy to development
./scripts/deploy.sh

# Or deploy to specific environment
ENVIRONMENT=staging ./scripts/deploy.sh
```

### Test

```bash
# Run unit tests
npm run test:unit

# Run integration tests (requires deployed stack)
npm run test:integration

# Test the API endpoint
curl -X POST https://YOUR_API_ENDPOINT/ingest \
  -H "Content-Type: application/json" \
  -d '{
    "source": "market.data",
    "detail-type": "market.event",
    "detail": {
      "type": "trade",
      "symbol": "AAPL",
      "price": 150.25,
      "quantity": 100
    }
  }'
```

### Destroy

```bash
./scripts/destroy.sh
```

## Documentation

- [Architecture Deep Dive](docs/ARCHITECTURE.md)
- [Component Guide](docs/COMPONENTS.md)
- [Cost Analysis](docs/COST_ANALYSIS.md)
- [Getting Started](docs/GETTING_STARTED.md)
- [Operational Runbook](docs/runbook.md)
- [Troubleshooting Guide](docs/troubleshooting.md)

## Trade-offs and Limitations

### NAT Gateway Cost
- **Trade-off**: NAT Gateway costs $45/month base + data transfer
- **Why**: Lambda functions need to call external APIs securely
- **Mitigation**: VPC endpoints reduce data transfer by 60-70%
- **Alternative**: Use Lambda in public subnets (not recommended for production)

### DynamoDB Global Tables
- **Trade-off**: Cross-region replication adds latency (typically <1 second)
- **Why**: Disaster recovery and business continuity requirements
- **Mitigation**: Read from local region, async replication to remote
- **Alternative**: Single-region table (not recommended for production)

### WAFv2 Support
- **Limitation**: HTTP APIs don't support WAFv2 association natively
- **Workaround**: Use CloudFront + WAFv2 in front of API Gateway
- **Alternative**: Use REST API instead of HTTP API (higher cost)

### Event Ordering
- **Limitation**: EventBridge and Lambda don't guarantee strict ordering
- **Mitigation**: Use DynamoDB conditional writes with timestamps
- **Alternative**: Use Kinesis Data Streams for strict ordering (higher cost)

### Lambda Cold Starts
- **Trade-off**: First invocation after idle period takes 1-2 seconds
- **Why**: Serverless architecture doesn't maintain warm instances
- **Mitigation**: ARM64 reduces cold start time by 20%, Provisioned Concurrency available
- **Cost**: Provisioned Concurrency adds ~$20/month per function

## Known Issues

1. **WAFv2 Association**: The optional WAF association uses a workaround ARN format that may not work. Use CloudFront for WAF protection.
2. **DynamoDB Replication Lag**: Cross-region replication is eventually consistent (typically <1s)
3. **VPC Cold Starts**: Lambda in VPC adds 200-500ms to first invocation

## Contributing

Contributions are welcome! See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## Security

For security issues, please email: rahul.ladumor@infratales.com

See [SECURITY.md](SECURITY.md) for our security policy.

## License

See [LICENSE](LICENSE) for terms and conditions.

## Acknowledgments

Built with AWS CDK and inspired by real-world financial analytics workloads.

---

**Originally created by Rahul Ladumor / InfraTales**
- GitHub: https://github.com/InfraTales
- Website: https://infratales.com
- Email: rahul.ladumor@infratales.com
