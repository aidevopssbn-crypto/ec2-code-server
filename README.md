# Terraform: VS Code Server on EC2

This repository contains a small Terraform project that provisions an EC2 instance running code-server (VS Code Server) on Ubuntu in the AWS default VPC and security group.

## Project layout
- `main.tf` - provider, data sources, security group rules, EC2 instance and user-data
- `variables.tf` - variables for AMI ID, instance type and key pair
- `outputs.tf` - outputs the instance public IP and VS Code URL

## Requirements
- Terraform 1.x (installed locally)
- AWS CLI configured with credentials that have EC2 permissions
- An existing EC2 key pair in the target region (name only, without `.pem` extension)

## Quick usage
1. Change to the project folder:

    ```powershell
    cd C:\PersonalFoldr\AIProject\mcp_aws\aws_tf_code
    ```

2. Initialize Terraform:

    ```powershell
    terraform init
    ```

3. See what will change (recommended):

    ```powershell
    terraform plan -var="key_pair_name=YOUR_KEY_PAIR_NAME"
    ```

4. Create resources:

    ```powershell
    terraform apply -var="key_pair_name=YOUR_KEY_PAIR_NAME"
    ```

5. (Optional) Create without manual confirmation:

    ```powershell
    terraform apply -auto-approve -var="key_pair_name=YOUR_KEY_PAIR_NAME"
    ```

6. Destroy resources when done:

    ```powershell
    terraform destroy -var="key_pair_name=YOUR_KEY_PAIR_NAME"
    ```

## Notes about variables
- `ami_id`: Default is an Ubuntu 22.04 LTS AMI for `us-east-1`. Change if you run in a different region.
- `instance_type`: Defaults to `t3.micro`. Change if needed.
- `key_pair_name`: Required. Use the name visible in the AWS Console (do not include `.pem`).

## How the user-data works
- The EC2 `user_data` performs package update and installs code-server using the official install script.
- It writes a code-server config with `Password: Alpha@1234` and attempts to enable/start the systemd service.
- The user-data output is logged by cloud-init to `/var/log/cloud-init-output.log` on the instance.

## Verify deployment
- After `terraform apply` the outputs will show:
  - `public_ip` - public address
  - `vscode_url` - `http://<public_ip>:8080`

- To confirm the user-data ran correctly:
  1. SSH into the instance (example):

    ```powershell
    ssh -i PATH\TO\aidevops.pem ubuntu@<public_ip>
    ```

  2. Check cloud-init logs:

    ```bash
    sudo cat /var/log/cloud-init-output.log
    ```

  3. Check user-data log if present:

    ```bash
    sudo cat /var/log/user-data.log
    ```

  4. Verify code-server status and logs:

    ```bash
    sudo systemctl status code-server@ubuntu
    sudo journalctl -u code-server@ubuntu -n 200
    ```

  5. Verify listening port:

    ```bash
    sudo ss -tulnp | grep :8080
    ```

## Troubleshooting
- InvalidKeyPair.NotFound: Use the key pair name (no `.pem`) and ensure it exists in the target region.
- User-data failures:
  - Inspect `/var/log/cloud-init-output.log` for errors during package install or service start.
  - If package installs fail due to held packages, try a manual apt fix (ssh in and run `sudo apt-get -f install`).
  - If code-server fails to start because of malformed YAML, check `/home/ubuntu/.config/code-server/config.yaml` for correct line breaks and indentation.
- Port access:
  - Ensure the security group (default VPC default SG) has ingress rules for `22` and `8080`.

## Security notes
- The default code-server password is `Alpha@1234` (insecure). For production change this to a strong secret or use TLS + auth.
- Opening 0.0.0.0/0 on port 22 and 8080 is insecure. Restrict to your IP where possible.

## Cleanup
- To remove everything use the `terraform destroy` command above.

If you'd like, I can:
- Harden the deployment (disable 0.0.0.0/0 access, add only your IP)
- Replace the static password with a hashed password or fetch a secret from AWS Secrets Manager
- Add a `user_data` script that retries package installs and logs to S3 for easier debugging
