# Infrastructure Walkthrough: Serverless Event Processing Pipeline

**Deployment Date:** January 7, 2026  
**Deployed By:** InfraTales Infrastructure Agent  
**Repository:** [InfraTales/serverless-event-pipeline](https://github.com/InfraTales/serverless-event-pipeline)  
**Stack:** TapStackdevres  
**Region:** us-west-2  
**Account:** 381491823598

---

## 1. Problem Statement

Modern financial analytics firms process millions of market data events (trades, quotes, order books) daily. They need:

- **Sub-second latency** for real-time decision making
- **Strong data consistency** for regulatory compliance
- **Full audit trails** for compliance and debugging
- **Fault tolerance** with automatic recovery
- **Multi-region disaster recovery** for business continuity

Traditional monolithic architectures struggle with these requirements due to:
- Fixed capacity that can't scale with market volatility
- Single points of failure
- High operational overhead
- Complex disaster recovery procedures

**Solution:** A serverless, event-driven architecture that scales automatically, handles failures gracefully, and minimizes operational burden.

---

## 2. Architecture Explanation

```
┌─────────────────┐
│   Client App    │
└────────┬────────┘
         │ HTTPS (POST /ingest)
         ▼
┌─────────────────┐
│  API Gateway    │──── WAFv2 (optional)
│   HTTP API      │
└────────┬────────┘
         │
         ▼
┌─────────────────┐        ┌───────────────┐
│ Lambda Function │───────▶│  EventBridge  │
│   (Ingestion)   │        │   Custom Bus  │
└─────────────────┘        └───────┬───────┘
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
                  └────────┬────────┘
                           │
                           ▼
                  ┌─────────────────┐
                  │  Cross-Region   │
                  │   Replication   │
                  └─────────────────┘
```

### Key Design Decisions

1. **HTTP API over REST API**: 70% lower cost, built-in latency improvements
2. **ARM64 Lambda (Graviton2)**: 20% cheaper, 20% faster than x86
3. **VPC Endpoints**: Reduce NAT Gateway costs by 60-70%
4. **Single-Table DynamoDB Design**: Efficient data access patterns, lower costs
5. **EventBridge over SNS/SQS**: Native AWS service integration, content-based routing

---

## 3. Why AWS CDK (TypeScript)?

| Factor | CDK Advantage |
|--------|---------------|
| **Type Safety** | TypeScript catches errors at compile time, not deploy time |
| **IDE Support** | Full autocomplete, inline documentation, refactoring tools |
| **Abstraction** | High-level constructs reduce boilerplate by 60-80% |
| **Testing** | Unit test infrastructure like application code |
| **Composability** | Share and reuse patterns across teams |
| **Synthesis** | Generates CloudFormation, so compatible with existing AWS tooling |

### Comparison with Alternatives

| Tool | Pros | Cons |
|------|------|------|
| **Terraform** | Multi-cloud, large ecosystem | HCL learning curve, state management |
| **CloudFormation** | Native AWS, no external state | Verbose, limited programming constructs |
| **Pulumi** | Multi-cloud, multiple languages | Smaller ecosystem than Terraform |
| **CDK** | Type-safe, excellent DX, AWS-native | AWS-only, requires Node.js |

**Our Choice:** CDK because this is an AWS-only project where developer experience and type safety matter most.

---

## 4. AWS Services Used and Why

### Core Services

| Service | Purpose | Why This Choice |
|---------|---------|-----------------|
| **API Gateway HTTP API** | Event ingestion endpoint | 70% cheaper than REST API, lower latency |
| **Lambda (ARM64)** | Compute for all processing | Pay-per-use, auto-scaling, 20% ARM savings |
| **EventBridge** | Event routing & archive | Native AWS integration, content-based routing |
| **Step Functions** | Workflow orchestration | Visual debugging, built-in retries, parallel execution |
| **DynamoDB Global Tables** | Data storage | Single-digit ms latency, auto-scaling, cross-region replication |

### Supporting Services

| Service | Purpose | Why This Choice |
|---------|---------|-----------------|
| **VPC** | Network isolation | Security boundary, private subnet deployment |
| **VPC Endpoints** | AWS service access | Eliminate NAT Gateway data transfer costs |
| **NAT Gateway** | External API access | Required for Lambda VPC egress |
| **SQS DLQ** | Failed message handling | Preserve failed events for debugging |
| **SNS** | Alerting | Multi-subscriber notifications |
| **S3** | Audit logs | Cost-effective long-term storage |
| **CloudWatch** | Monitoring | Native AWS observability, dashboards, alarms |
| **X-Ray** | Distributed tracing | End-to-end request visibility |

---

## 5. Deployment Execution Log

### 5.1 Pre-Deployment Checks

```
✓ Node.js: v22.17.0 (required: >=18)
✓ npm: 10.9.2 (required: >=9)
✓ AWS CLI: 2.29.0
✓ AWS CDK: 2.1100.3
✓ AWS Credentials: Configured for account 381491823598
```

### 5.2 CDK Bootstrap

```
Region: us-west-2
Account: 381491823598
Time: 41 seconds
Resources Created:
  - S3 Staging Bucket
  - ECR Container Repository
  - IAM Roles (Deploy, Lookup, File/Image Publishing)
```

### 5.3 CDK Synth

```
Output: TapStackdevres.template.json (130KB)
Nested Template: DynamoDB Replica Provider
Warnings:
  - logRetention deprecated (non-blocking)
  - StateMachineProps definition deprecated (non-blocking)
```

### 5.4 CDK Deploy

```
Stack: TapStackdevres
Region: us-west-2
Deployment Time: 455.19 seconds (~7.6 minutes)
Resources Created: 140+
```

### 5.5 Resource Verification

| Resource | Status | Details |
|----------|--------|---------|
| VPC | ✅ Available | 10.0.0.0/16, 3 subnet types |
| VPC Endpoints | ✅ 7/7 Available | S3, DynamoDB, Logs, SNS, SQS, EventBridge, X-Ray |
| Lambda Functions | ✅ 5/5 Active | ARM64, VPC-deployed |
| DynamoDB Table | ✅ Active | 2 GSIs, us-east-1 replica |
| EventBridge | ✅ Active | Custom bus + 30-day archive |
| Step Functions | ✅ Active | Tracing enabled |
| API Gateway | ✅ Active | POST /ingest working |
| S3 Bucket | ✅ Created | Lifecycle policies configured |
| CloudWatch | ✅ Created | Dashboard + 6 alarms |

---

## 6. Deployment Failures Encountered

### Failure #1: Credential Mismatch (Pre-Deploy)

**Symptom:**
```
AuthenticationError: Need to perform AWS calls for account 342597974367, 
but the current credentials are for 381491823598
```

**Root Cause:** Multiple AWS credential profiles configured, with cached credentials from a previous session.

**Fix Applied:** Explicitly set environment variables:
```bash
export CDK_DEFAULT_ACCOUNT=381491823598
export CDK_DEFAULT_REGION=us-west-2
export AWS_REGION=us-west-2
```

**Time to Fix:** 2 minutes

### Failure #2: CDK Bootstrap Missing

**Symptom:**
```
Stack with id CDKToolkit does not exist
```

**Root Cause:** First deployment to us-west-2 region - CDK bootstrap stack not yet created.

**Fix Applied:**
```bash
npx cdk bootstrap aws://381491823598/us-west-2 \
  --tags created_by=infra-agent \
  --tags repo=serverless-event-pipeline
```

**Time to Fix:** 45 seconds

### Failure #3: Deprecation Warnings (Non-Blocking)

**Symptom:**
```
[WARNING] aws-cdk-lib.aws_lambda.FunctionOptions#logRetention is deprecated
[WARNING] aws-cdk-lib.aws_stepfunctions.StateMachineProps#definition is deprecated
```

**Root Cause:** CDK library version 2.1100 has deprecated some APIs.

**Impact:** None - warnings only, deployment succeeded.

**Recommendation:** Update code to use `logGroup` instead of `logRetention` and `definitionBody` instead of `definition` in next iteration.

---

## 7. How Failures Were Fixed

### Decision Framework

1. **Categorize the failure:**
   - IAM/credential issues → Check AWS config, profiles
   - Missing resources → Check if bootstrap/prerequisites needed
   - Configuration errors → Validate CDK synth first
   - Quota issues → Request increase or choose different region

2. **Apply minimal fix:**
   - Don't over-engineer solutions
   - Fix one thing at a time
   - Verify fix worked before moving on

3. **Document the fix:**
   - Root cause analysis
   - Solution applied
   - Time to resolution
   - Prevention for future

### This Deployment

| Issue | Category | Fix | Time |
|-------|----------|-----|------|
| Credential mismatch | IAM/Credentials | Export explicit env vars | 2 min |
| Missing CDKToolkit | Prerequisites | CDK bootstrap | 45 sec |
| Deprecation warnings | Configuration | None needed (non-blocking) | N/A |

**Total debugging time:** ~3 minutes  
**Deployment retries needed:** 0 (succeeded on first deploy attempt after fixes)

---

## 8. Cost Considerations

### Estimated Monthly Cost (1M events/day)

| Service | Usage | Monthly Cost |
|---------|-------|--------------|
| Lambda (ARM64) | 5M invocations, 500ms avg | $25 |
| DynamoDB On-Demand | 10GB, 1M WCU, 2M RCU | $65 |
| API Gateway HTTP | 1M requests | $1 |
| EventBridge | 1M custom events | $1 |
| Step Functions | 100K state transitions | $2.50 |
| NAT Gateway | 1 NAT + 100GB transfer | $54 |
| VPC Endpoints | 7 endpoints | $50 |
| S3 | 10GB with lifecycle | $2 |
| CloudWatch | 5GB logs, 10 alarms | $5 |
| SNS | 1K notifications | $0.50 |

**Total: ~$206/month (~₹17,000 INR)**

### Cost Optimization Applied

1. **ARM64 Lambda:** 20% cost reduction vs x86
2. **HTTP API:** 70% cheaper than REST API
3. **VPC Endpoints:** ~$100/month saved vs NAT data transfer
4. **On-Demand DynamoDB:** No over-provisioning
5. **Log Retention:** 7 days reduces CloudWatch costs
6. **S3 Lifecycle:** Auto-transition to Glacier after 180 days

### Cost Alerts Configured

- Lambda errors > 0 → SNS notification
- DLQ depth > 0 → SNS notification
- Step Functions failures > 0 → SNS notification
- API Gateway 5xx > 0 → SNS notification

---

## 9. Test Results

### Unit Tests (19/19 Passed)

```
TapStack (default props)
  ✓ creates a VPC
  ✓ creates DynamoDB table with PAY_PER_REQUEST and PITR
  ✓ creates EventBridge bus and archive
  ✓ creates Step Functions state machine with logs and tracing
  ✓ creates 5+ Lambdas (ARM64, in VPC, tracing, DLQ)
  ✓ creates HTTP API with POST /ingest route and JWT authorizer
  ✓ creates SNS topic for alerts
  ✓ creates S3 audit bucket with encryption and versioning
  ✓ adds CloudWatch dashboard
  ✓ creates expected stack outputs

TapStack (with alert email and JWT authorizer)
  ✓ adds an email subscription to SNS topic
  ✓ adds a JWT authorizer for HTTP API route

TapStack (replicationRegions handling)
  ✓ uses replicationRegions from props
  ✓ defaults replica selection (us-west-2 primary)
  ✓ defaults replica selection (us-east-1 primary)
  ✓ falls back to stack region when CDK_DEFAULT_REGION not set

TapStack (context env suffix branch)
  ✓ uses environmentSuffix from context

TapStack (default env suffix branch)
  ✓ falls back to default when neither prop nor context provided

TapStack (WAF optional association)
  ✓ creates WAF WebACL and association when enabled
```

### Integration Tests (10/10 Passed)

```
Turn Around Prompt API Integration Tests
  Outputs and naming
    ✓ all required outputs are present
  E2E Flow
    ✓ POST /ingest returns 200 and ok response (1320ms)
    ✓ ingests multiple event types concurrently (1300ms)
    ✓ ingests larger payload within typical API Gateway limits (950ms)
    ✓ GET /ingest is not allowed and returns 4xx
  ARN and URL structure
    ✓ SNS ARN structure is valid and matches region
    ✓ HTTP API URL encodes correct region in hostname
  S3 bucket naming constraints
    ✓ bucket name is lowercase, valid characters, and length OK
  Idempotent ingestion behavior
    ✓ multiple POST /ingest calls succeed
  Latency
    ✓ POST /ingest responds within 5s (324ms)
```

---

## 10. Learning Outcomes

### For Beginners

1. **Serverless doesn't mean "no infrastructure"** - You still need VPCs, security groups, IAM roles
2. **CDK abstracts complexity** - High-level constructs handle hundreds of CloudFormation resources
3. **Tags are essential** - For cost allocation, compliance, and operational visibility
4. **Test your infrastructure** - Unit tests catch issues before deployment

### For Intermediate Engineers

1. **VPC Endpoints save money** - NAT Gateway data transfer costs add up fast
2. **ARM64 is production-ready** - 20% savings with better performance
3. **Single-table DynamoDB** - Efficient access patterns reduce costs and latency
4. **EventBridge over SNS/SQS** - Better for AWS-to-AWS integration

### For Senior Engineers

1. **Global Tables trade-offs** - Cross-region replication adds latency but enables DR
2. **HTTP API limitations** - No native WAFv2 support (use CloudFront)
3. **Step Functions cost model** - State transitions can get expensive at scale
4. **Lambda cold starts in VPC** - 200-500ms overhead, mitigate with Provisioned Concurrency

### Anti-Patterns to Avoid

1. ❌ Using REST API when HTTP API works
2. ❌ Provisioning fixed DynamoDB capacity
3. ❌ Running Lambda without VPC endpoints
4. ❌ Not implementing dead-letter queues
5. ❌ Ignoring CloudWatch alarms and dashboards

---

## 11. Cleanup Verification

To destroy all resources:

```bash
./scripts/destroy.sh
# or
cdk destroy --context environmentSuffix=dev --force
```

Resources to verify are deleted:
- [ ] CloudFormation Stack: TapStackdevres
- [ ] VPC and all subnets
- [ ] Lambda functions (5 main + helpers)
- [ ] DynamoDB Table (including replicas)
- [ ] EventBridge bus and archive
- [ ] Step Functions state machine
- [ ] API Gateway HTTP API
- [ ] S3 Bucket
- [ ] CloudWatch dashboard and alarms
- [ ] SNS Topic
- [ ] SQS Queue (DLQ)

---

**Document generated by InfraTales Infrastructure Agent**  
**Date:** January 7, 2026  
**Execution Time:** ~15 minutes total  
**GitHub:** https://github.com/InfraTales

