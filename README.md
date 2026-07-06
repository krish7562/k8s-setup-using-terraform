# Terraform Kubernetes Cluster Setup on AWS

This Terraform configuration automates the deployment of a Kubernetes cluster on AWS EC2 instances, including 1 master node and 3 worker nodes.

---

## Prerequisites

### 1. **AWS Account & Credentials**
- Active AWS account with appropriate IAM permissions
- AWS CLI configured with credentials:
  ```powershell
  aws configure
  ```
  Or set environment variables:
  ```powershell
  $env:AWS_ACCESS_KEY_ID = "your-access-key"
  $env:AWS_SECRET_ACCESS_KEY = "your-secret-key"
  $env:AWS_DEFAULT_REGION = "us-east-1"
  ```
- IAM permissions required:
  - EC2 (create instances, security groups)
  - VPC (create VPC, subnets, internet gateways, route tables)
  - Key Pairs management

### 2. **Terraform**
- **Terraform** v1.5 or higher
  - Download from: https://www.terraform.io/downloads.html
  - Verify installation:
    ```powershell
    terraform --version
    ```

### 3. **AWS Resources**

#### EC2 Key Pair
- Create an AWS EC2 key pair in the target region (us-east-1):
  ```bash
  aws ec2 create-key-pair --key-name interview-server --region us-east-1 --query 'KeyMaterial' --output text > interview-server.pem
  ```
  - Or create via AWS Console: EC2 → Key Pairs → Create Key Pair
  - **Default name**: `interview-server` (configurable in `terraform.tfvars`)
  - Save the `.pem` file securely

#### AMI ID
- **Default AMI**: `ami-0f8a61b66d1accaee` (Ubuntu 20.04 LTS in us-east-1)
- This is a Ubuntu AMI with required dependencies for Kubernetes
- If using a different region, update the AMI ID accordingly
- Verify AMI in your region:
  ```bash
  aws ec2 describe-images --owners 099720109477 --filters "Name=name,Values=ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*" --region us-east-1
  ```

### 4. **System Requirements**
- **OS**: Windows, macOS, or Linux
- **Memory**: Minimum 2GB RAM on local machine
- **Disk Space**: ~500MB for Terraform and tools
- **Network**: Internet connectivity to access AWS APIs

### 5. **Optional Tools**
- **AWS CLI**: For managing AWS resources from command line
  - Download: https://aws.amazon.com/cli/
  - Verify: `aws --version`
- **kubectl**: To interact with the Kubernetes cluster after deployment
  - Download: https://kubernetes.io/docs/tasks/tools/
- **SSH Client**: To connect to EC2 instances (built-in on most systems)

---

## Configuration Files

### Required Files
- `provider.tf` - AWS provider configuration
- `variables.tf` - Variable definitions
- `master.tf` - Master node configuration
- `workers.tf` - Worker nodes configuration
- `network.tf` - VPC, subnet, and networking setup
- `security.tf` - Security groups and firewall rules
- `outputs.tf` - Output values (master IP, worker IPs)
- `terraform.tfvars` - Variable values (created or customized as needed)
- `userdata/master.sh` - Master node initialization script
- `userdata/worker.sh` - Worker node initialization script

### Configuration Variables

Edit `terraform.tfvars` to customize:
```hcl
aws_region = "us-east-1"        # AWS region for deployment
key_name   = "interview-server"  # EC2 key pair name
ami_id     = "ami-0f8a61b66d1accaee"  # Ubuntu AMI ID
my_ip      = "0.0.0.0/0"         # IP for SSH access (restrict for security)
```

---

## Infrastructure Details

### Master Node
- **Instance Type**: `m7i-flex.large` (2 vCPU, 8GB RAM)
- **Root Volume**: 25GB
- **Runs**: Kubernetes Master components (API Server, Controller Manager, etc.)

### Worker Nodes (3x)
- **Instance Type**: `t3.micro` (1 vCPU, 1GB RAM)
- **Root Volume**: 15GB each
- **Runs**: Kubernetes Worker components (Kubelet, Container Runtime, etc.)

### Networking
- **VPC CIDR**: 10.0.0.0/16
- **Subnet CIDR**: 10.0.1.0/24
- **Internet Gateway**: Enables public internet access
- **Security Group**: Controls inbound/outbound traffic

---

## Deployment Steps

### Step 1: Initialize Terraform
```powershell
cd c:\Users\Administrator\Pictures\terraform-k8s_setup
terraform init
```

### Step 2: Validate Configuration
```powershell
terraform validate
```

### Step 3: Review Planned Changes
```powershell
terraform plan -out=tfplan
```

### Step 4: Apply Configuration
```powershell
terraform apply tfplan
```

### Step 5: Retrieve Outputs
```powershell
terraform output
```
This displays master and worker node IP addresses.

---

## Post-Deployment

After successful deployment:

1. **SSH into Master Node**:
   ```bash
   ssh -i interview-server.pem ubuntu@<master_public_ip>
   ```

2. **Verify Kubernetes Cluster**:
   ```bash
   kubectl get nodes
   kubectl get pods --all-namespaces
   ```

3. **Check Node Status**:
   ```bash
   kubectl describe node <node-name>
   ```

---

## Cleanup

To destroy all AWS resources:
```powershell
terraform destroy
```

Confirm when prompted. This will:
- Terminate all EC2 instances
- Delete VPC, subnets, and gateways
- Remove security groups
- Clean up associated resources

---

## Troubleshooting

### Common Issues

1. **AWS Credentials Not Found**
   - Ensure AWS CLI is configured: `aws configure`
   - Check environment variables are set correctly

2. **EC2 Key Pair Not Found**
   - Create the key pair in AWS before running Terraform
   - Ensure key name matches `key_name` in `terraform.tfvars`

3. **Invalid AMI ID**
   - Verify AMI exists in your AWS region
   - Update `ami_id` in `terraform.tfvars` if needed

4. **Insufficient AWS Permissions**
   - Check IAM user has EC2, VPC, and security group permissions
   - Review IAM policy for required actions

5. **Deployment Timeout**
   - EC2 instances may take 5-10 minutes to fully initialize
   - Check AWS Console for instance status
   - Review Security Group rules

### Logs & Debugging
- Check Terraform logs: `terraform apply -input=false -auto-approve`
- Review AWS Console for instance/network issues
- SSH into instances and check `/var/log/cloud-init-output.log`

---

## Costs

**Estimated Monthly Costs** (approximate, US-East-1):
- 1x m7i-flex.large: ~$80
- 3x t3.micro: ~$9
- Data transfer, storage: ~$10-20
- **Total: ~$100-110/month**

Use `terraform destroy` to stop charges when not in use.

---

## Security Considerations

⚠️ **Important**:
- Restrict `my_ip` in `terraform.tfvars` to your actual IP for SSH access (not `0.0.0.0/0`)
- Store `.pem` files securely; never commit to version control
- Use AWS Secrets Manager for sensitive data
- Regularly update AMI to latest security patches
- Review Security Group rules for least privilege access

---

## Support & Documentation

- **Terraform Docs**: https://www.terraform.io/docs/
- **AWS Provider**: https://registry.terraform.io/providers/hashicorp/aws/latest/docs
- **Kubernetes Docs**: https://kubernetes.io/docs/
- **AWS Documentation**: https://docs.aws.amazon.com/

---

## License

This Terraform configuration is provided as-is for educational and testing purposes.

---

**Last Updated**: July 6, 2026
