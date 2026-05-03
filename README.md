# Azure Lab: Deploying Nessus with Terraform

** Part 2 of 2: Cloud Automation with Infrastructure as Code**

*This project covers the automated cloud deployment of a Nessus scanner into an existing Azure environment. To see the foundational, on-premises manual configuration and remediation lab, check out* [Nessus Vulnerability Scanning & Remediation](https://github.com/Dane139/nessus-home-lab)

I built this project to get some hands-on practice with what actually happens *after* an initial cloud deployment. Standing up a network from scratch is one thing, but securely dropping a vulnerability scanner into an already locked-down environment without breaking anything is a totally different challenge.

## What I Used
* **Cloud:** Microsoft Azure
* **IaC:** Terraform
* **Security:** Tenable Nessus Essentials
* **OS:** Ubuntu 22.04 (Scanner), Windows Server 2025 (Target)
* **Tools:** PowerShell, SSH, SCP

## How I Set It Up

![Azure Portal showing Nessus and AD VMs running](assets/azure-vms.png)

I didn't want to build a standalone network just for this scanner. Instead, I wrote a Terraform `data` block to inject a new Ubuntu VM right into my existing Active Directory Virtual Network (`ad-vnet`). It sits right next to my Windows Domain Controller. 

Doing it this way meant all my scanning traffic stayed completely internal. None of the scan traffic ever touched the public internet, which is exactly how you'd want it set up in an actual enterprise environment.

![Terraform State List output in terminal](assets/terraform-state-list.png)

## Things That Broke (And How I Fixed Them)

Unfortunately, this wasn't just a simple deployment. I hit a couple of walls that forced me to do some troubleshooting. 

### 1. The Automated Download Block
I originally tried to pull the Nessus installation package straight to my Azure Ubuntu server using a `curl` command. Tenable's servers immediately blocked it, sending me a useless 230-byte file instead. 

**The Fix:** I downloaded the package manually to my local VirtualBox control node. From there, I used SCP (Secure Copy Protocol) to push the file through my SSH tunnel directly onto the Azure server so I could finally unpack it.

### 2. The 100% Packet Loss Mystery
When I ran my first discovery scan, it finished in 3 seconds and found absolutely nothing. I SSH'd into the Linux scanner and pinged the Windows server. 100% packet loss, even though they were on the exact same virtual subnet.

The first step was to see if the Windows OS was the problem, so I RDP'd in and completely disabled the Windows Defender Firewall. The ping *still* failed. That proved the traffic was getting killed by Azure before it even reached the server.

* **Fixing the Cloud Layer:** My original Terraform code for the environment had a custom `Deny-All-Inbound` Network Security Group (NSG) rule. To fix the routing without causing "state drift" in Terraform, I went back into my original infrastructure code and added a new Priority 110 NSG rule to explicitly whitelist my Nessus internal IP (`10.0.1.10`).
* **Fixing the OS Layer:** Once Azure was letting the traffic through, I immediately turned the Windows Defender Firewall **back on** to keep things secure. Then, I wrote a quick PowerShell rule to allow inbound ICMPv4 echo requests so Nessus could successfully ping the machine to verify it was alive before scanning.

## The Results

![Nessus Credentialed Scan showing 35 Vulnerabilities](assets/nessus-scan.png)

Once the routing was actually working, I then ran a credentialed scan in Nessus. 

*(Note: It did flag Port 3389 for a self-signed SSL certificate, but since this is internal RDP traffic in a private cloud, I just marked that as an accepted risk).*

## What I Actually Learned
* **Terraform State Management:** How to update live infrastructure code to add new tools without wrecking the existing setup.
* **Cloud vs. OS Firewalls:** Troubleshooting this taught me a lot about isolating network variables and the distinct differences between an Azure NSG and a local Windows firewall.
* **Context is Everything:** Seeing the massive gap between an unauthenticated scan and a credentialed scan really highlighted why you need credentials to get actual visibility into a system.