# Data Flow

This document traces how a request travels through the infrastructure from the end-user's browser to the application backend and back, highlighting where encryption is applied and where API calls are audited.

```mermaid
sequenceDiagram
    participant Browser
    participant ALB as ALB (Public Subnet)
    participant EC2 as EC2 App Instance (Private Subnet)
    participant S3 as Amazon S3
    participant KMS as AWS KMS
    participant CloudTrail as CloudTrail

    Browser->>ALB: HTTPS request (TLS 1.2+, ACM cert)
    Note over ALB: WAF rules evaluated.<br/>ALB terminates TLS,<br/>inspects headers.
    ALB->>EC2: Forward request (HTTPS, internal TLS policy)
    Note over EC2: Processes request,<br/>identifies required object.
    EC2->>S3: GetObject (via VPC gateway endpoint)
    Note over S3: Object stored with SSE-KMS.<br/>S3 requests data key from KMS.
    S3->>KMS: Decrypt data key (GenerateDataKey / Decrypt)
    Note over CloudTrail: All API calls logged<br/>(S3 data events, KMS calls,<br/>EC2 metadata calls).
    KMS-->>S3: Decrypted data key (in-memory only)
    Note over S3: Decrypts object in memory.<br/>Data key never written to disk.
    S3-->>EC2: Object data (plaintext over TLS via VPC endpoint)
    EC2-->>ALB: Response (HTTPS, internal TLS)
    ALB-->>Browser: HTTPS response (TLS 1.2+, ACM cert)
    Note over CloudTrail: ALB access log entry written.<br/>VPC Flow Log entry written.
```

---

## Encryption in Transit

All data moving between components is encrypted using TLS:

### Browser to ALB

The ALB listener is configured for HTTPS (port 443) only. HTTP (port 80) requests are redirected to HTTPS with a 301 permanent redirect. The TLS policy enforces a minimum of TLS 1.2 (`ELBSecurityPolicy-TLS13-1-2-2021-06`), which also supports TLS 1.3 for clients that offer it. The certificate is provisioned and automatically renewed by AWS Certificate Manager (ACM). HSTS headers are injected to instruct browsers to always use HTTPS for future requests.

### ALB to EC2

Traffic between the ALB and EC2 instances in the target group uses HTTPS. The ALB is configured with an HTTPS listener on the target group, and EC2 instances present a self-signed or ACM private CA certificate. This ensures the connection is encrypted even within the VPC's private subnets.

### EC2 to S3 (via VPC Gateway Endpoint)

Traffic from EC2 to S3 travels over the VPC gateway endpoint, which keeps packets within the AWS network and never traverses the public internet. The AWS SDK enforces HTTPS for all S3 API calls by default. Certificate validation is performed by the SDK against the S3 service's public certificate.

### EC2 to KMS

KMS API calls are made over HTTPS through the VPC interface endpoint (if configured) or the AWS public endpoint over TLS 1.2+. Credentials used for these calls are obtained from the EC2 instance profile via IMDSv2.

---

## Encryption at Rest

### S3 Object Encryption (SSE-KMS)

All S3 objects are encrypted using Server-Side Encryption with a customer-managed KMS key (SSE-KMS). When an object is stored:
1. S3 requests a data encryption key (DEK) from KMS using `GenerateDataKey`.
2. S3 uses the plaintext DEK to encrypt the object's data.
3. S3 stores the encrypted DEK alongside the encrypted object.
4. The plaintext DEK is discarded from memory.

When an authorized principal reads the object:
1. S3 sends the encrypted DEK to KMS with a `Decrypt` call.
2. KMS decrypts the DEK (after verifying the caller's IAM permissions and key policy).
3. S3 uses the plaintext DEK in-memory to decrypt the object and streams the plaintext to the caller.
4. The plaintext DEK is discarded from memory immediately.

This envelope encryption pattern means the KMS key itself never touches the data; it only protects the data key. Bucket-level encryption settings enforce that no object can be stored without SSE-KMS, regardless of what the uploader requests.

### EBS Volume Encryption

EC2 instance root and data EBS volumes are encrypted with a separate customer-managed KMS key. Volume encryption is enforced at the account level via a Service Control Policy (SCP) that denies `ec2:CreateVolume` without `Encrypted: true`.

### CloudTrail Log Encryption

CloudTrail delivers log files to an S3 bucket encrypted with a dedicated KMS CMK. Log file integrity validation is enabled, producing SHA-256 hash digests for each log delivery that can be used to verify logs have not been tampered with after delivery.

---

## Audit Trail

Every API call depicted in the sequence diagram is captured by CloudTrail as a structured JSON event with the caller identity, source IP, timestamp, request parameters, and response code. S3 data events (GetObject, PutObject, DeleteObject) and KMS API events are specifically enabled in addition to the default management event trail. CloudWatch Metric Filters on the CloudTrail log group trigger alarms for security-sensitive patterns (e.g., KMS key deletion scheduled, S3 public access re-enabled, root account login).
