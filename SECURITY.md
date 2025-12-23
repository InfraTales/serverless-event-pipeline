# Security Policy

## Supported Versions

We release patches for security vulnerabilities for the following versions:

| Version | Supported          |
| ------- | ------------------ |
| 1.x.x   | :white_check_mark: |
| < 1.0   | :x:                |

## Reporting a Vulnerability

**Please do not report security vulnerabilities through public GitHub issues.**

Instead, please report them via email to: rahul.ladumor@infratales.com

You should receive a response within 48 hours. If for some reason you do not, please follow up via email to ensure we received your original message.

Please include the following information (as much as you can provide):

* Type of issue (e.g. injection, authentication bypass, data exposure, etc.)
* Full paths of source file(s) related to the manifestation of the issue
* The location of the affected source code (tag/branch/commit or direct URL)
* Any special configuration required to reproduce the issue
* Step-by-step instructions to reproduce the issue
* Proof-of-concept or exploit code (if possible)
* Impact of the issue, including how an attacker might exploit it

This information will help us triage your report more quickly.

## Security Best Practices

When deploying this infrastructure:

### AWS Credentials

- **Never commit AWS credentials** to the repository
- Use IAM roles with least-privilege permissions
- Enable MFA for AWS console access
- Rotate access keys regularly
- Use AWS Secrets Manager for sensitive data

### Infrastructure Security

- **VPC**: All Lambda functions deployed in VPC private subnets
- **NAT Gateway**: Secure egress for external API calls
- **VPC Endpoints**: Reduce NAT usage and improve security
- **Encryption**:
  - At rest: DynamoDB encryption, S3 encryption
  - In transit: TLS 1.2+ for all service communication
- **IAM**: Least-privilege policies for all Lambda functions
- **Security Groups**: Restrictive ingress rules
- **Monitoring**: CloudWatch alarms and X-Ray tracing for security events

### Event Processing Security

- **API Gateway**: JWT-based authentication for HTTP API
- **EventBridge**: Content-based filtering for event routing
- **Dead Letter Queues**: Capture failed messages for analysis
- **Lambda Destinations**: Route failure events to SNS for alerting

### Data Security

- **DynamoDB**: Point-in-time recovery enabled
- **Cross-Region Replication**: Disaster recovery capability
- **S3 Audit Logs**: Versioning and encryption enabled
- **Lifecycle Policies**: Automatic data archival to Glacier

### Code Security

- Run `npm audit` regularly to check for vulnerabilities
- Keep dependencies up to date
- Review third-party packages before use
- Use TypeScript strict mode for type safety

### Deployment Security

- **Development**: Use separate AWS accounts from production
- **Testing**: Never use production data in test environments
- **Secrets**: Use environment variables or AWS Secrets Manager
- **Access**: Implement least-privilege IAM policies
- **CI/CD**: Secure deployment pipelines with proper authentication

### Security Checklist

Before deploying to production:

- [ ] Enable CloudTrail for audit logging
- [ ] Configure AWS Config for compliance monitoring
- [ ] Set up AWS GuardDuty for threat detection
- [ ] Enable VPC Flow Logs
- [ ] Configure Security Hub for security standards
- [ ] Review all IAM policies for least privilege
- [ ] Enable encryption for all data stores
- [ ] Configure backup and disaster recovery
- [ ] Set up monitoring and alerting
- [ ] Document security procedures
- [ ] Train team on security best practices
- [ ] Conduct security review
- [ ] Test disaster recovery procedures

### Known Considerations

#### API Gateway Security

- Use JWT authorizers for authentication
- Enable CloudWatch logging for API requests
- Consider WAFv2 (note: HTTP API support is limited)
- Implement rate limiting via Lambda throttling

#### Lambda Security

- Execution roles with minimal permissions
- Environment variables for configuration (not secrets)
- VPC configuration for network isolation
- X-Ray tracing enabled for security monitoring
- Dead letter queues for failed invocations

#### DynamoDB Security

- IAM roles for authentication
- Fine-grained access control
- Point-in-time recovery enabled
- Encryption at rest enabled
- Global table replication for disaster recovery

#### EventBridge Security

- Content-based filtering for event routing
- Archive and replay for event recovery
- IAM policies for put events permission
- CloudWatch Logs for event auditing

#### Step Functions Security

- IAM service roles with least privilege
- CloudWatch Logs for execution history
- X-Ray tracing for distributed debugging
- Error handling and retry logic

### Responsible Disclosure

We follow the principle of responsible disclosure:

1. Report received and acknowledged within 48 hours
2. Issue investigated and confirmed
3. Patch developed and tested
4. Security advisory drafted
5. Patch released with security advisory
6. Public disclosure after users have time to update

We appreciate your efforts to responsibly disclose your findings and will make every effort to acknowledge your contributions.

## Security Updates

Security updates will be released as soon as possible after a vulnerability is confirmed. Updates will be announced via:

- GitHub Security Advisories
- Repository releases page
- README security section

## Questions

If you have questions about this security policy, please open a GitHub Discussion or contact the maintainers.

## Attribution

This security policy is based on best practices from:
- [OWASP](https://owasp.org/)
- [AWS Security Best Practices](https://aws.amazon.com/security/best-practices/)
- [GitHub Security Best Practices](https://docs.github.com/en/code-security)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)

---

Originally created by Rahul Ladumor / InfraTales
