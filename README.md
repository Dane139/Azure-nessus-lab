# Azure Lab: Deploying Nessus with Terraform

** Part 2 of 2: Cloud Automation with Infrastructure as Code**

*This project covers the automated cloud deployment of a Nessus scanner into an existing Azure environment. To see the foundational, on-premises manual configuration and remediation lab, check out* [Nessus Vulnerability Scanning & Remediation](https://github.com/Dane139/nessus-home-lab)

## Implementation Overview
This repository contains the Infrastructure as Code (IaC) to deploy and configure a Tenable Nessus Essentials scanner within a "Zero-Trust" Azure environment. The project focuses on the tactical placement of security tools into existing virtual networks and the remediation of network-level blocks that impede security audits.

### The Stack
* **Cloud Provider:** Microsoft Azure
* **Provisioning:** Terraform (HCL)
* **Scanner:** Tenable Nessus Professional/Essentials
* **Targets:** Windows Server 2025, Ubuntu 22.04
* **Security Model:** Zero Public Exposure (Private Subnet Scanning)

![Architecture](./assets/nessus-thumbnail.jpg)


## Technical Architecture

### 1. Surgical IaC Injection
* **Data Blocks:** Utilized Terraform `data` sources to reference an existing Active Directory VNet without redeploying the core infrastructure. This allowed the scanner to be injected directly into the target environment’s backbone.
* **Internal Routing:** Configured the scanner to remain 100% internal, ensuring that sensitive vulnerability telemetry never crossed the public internet during transit to the indexer.

### 2. Credentialed Visibility
* **Authenticated Scans:** Configured dedicated service accounts and WMI/Remote Registry permissions to transition from surface-level "Discovery" scans to deep-OS "Credentialed" assessments.
* **Hardened Perimeter:** Maintained a "Deny-All" baseline on all target NSGs, using the scanner as a controlled exception to test internal security posture.

![Azure Portal showing Nessus and AD VMs running](assets/azure-vms.png)

---

![Terraform State List output in terminal](assets/terraform-state-list.png)


## Critical Troubleshooting & Edge Cases

* **The 100% Packet Loss Mystery:**
    * **Issue:** Post-deployment, the scanner could not reach targets on its own subnet (0 hosts found).
    * **The Cloud Layer Fix:** Updated the Terraform HCL to include a Priority 110 NSG rule explicitly whitelisting the scanner’s internal IP.
    * **The OS Layer Fix:** Discovered that even with Azure clear, the local Windows Firewall was dropping ICMP traffic. Authored a targeted PowerShell rule to allow inbound Echo Requests strictly from the Nessus IP, enabling "Host Alive" verification.
* **The Automated Download Block:**
    * **Issue:** Tenable's servers blocked direct `curl` requests from the Azure Ubuntu instance.
    * **Fix:** Pivoted to a manual package pull on a local node, followed by SCP (Secure Copy Protocol) to push the installation binary through an SSH tunnel to the Azure host.

## The Results

![Nessus Credentialed Scan showing 35 Vulnerabilities](assets/nessus-scan.png)

Once the routing was actually working, I then ran a credentialed scan in Nessus. 

*(Note: It did flag Port 3389 for a self-signed SSL certificate, but since this is internal RDP traffic in a private cloud, I just marked that as an accepted risk).*

## 🚀 Enterprise Scaling Roadmap
1. **Azure Key Vault Integration:** Dynamically pull scan credentials from a Key Vault at runtime to ensure zero-secret exposure in the Nessus configuration.
2. **Automated Remediation Workflows:** Integrate scan outputs with Azure Update Manager to automatically trigger patching for Critical vulnerabilities found during weekly audits.
3. **Internal Load Balancing:** Scale the scanning architecture by deploying multiple nodes behind an internal Load Balancer to handle large-scale enterprise subnets.

---

## What I Actually Learned
* **Terraform State Management:** How to update live infrastructure code to add new tools without wrecking the existing setup.
* **Cloud vs. OS Firewalls:** Troubleshooting this taught me a lot about isolating network variables and the distinct differences between an Azure NSG and a local Windows firewall.
* **Context is Everything:** Seeing the massive gap between an unauthenticated scan and a credentialed scan really highlighted why you need credentials to get actual visibility into a system.

---

**[View the Security Configurations](./main.tf)**