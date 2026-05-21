# Environment Fingerprint Report

**Generated:** 2026-05-21 17:44 UTC  
**Session ID:** session_01Va3y8579nPgUs8gzNZQv9P

---

## Executive Summary

This environment is a **Firecracker microVM** running on **Google Cloud (GCP)**, managed by Anthropic's Claude Code infrastructure. It provides an isolated, ephemeral execution environment for Claude Code sessions.

---

## Infrastructure Stack

| Layer | Technology | Details |
|-------|------------|---------|
| Cloud Provider | Google Cloud Platform | Region: us-central1 (Iowa) |
| Hypervisor | Firecracker | AWS-developed lightweight VMM |
| Guest OS | Ubuntu 24.04.4 LTS | Noble Numbat |
| Kernel | Linux 6.18.5 | Custom build by Anthropic |
| Init System | process_api | Custom init (not systemd) |
| Container Signal | `/run/systemd/container=docker` | For compatibility |

## Hardware (Virtual)

| Resource | Value |
|----------|-------|
| CPU | Intel Xeon @ 2.80GHz (4 vCPUs) |
| Architecture | x86_64 with AVX-512 |
| Memory | 16 GB |
| Root Disk | 256 GB (ext4, /dev/vda) |
| Additional Disks | squashfs images for claude-code, env-runner, skills |

## Network Configuration

| Property | Value |
|----------|-------|
| Hostname | vm |
| Internal IP | 192.0.2.2/24 |
| Gateway | 192.0.2.1 |
| External IP | 34.135.250.196 (GCP) |
| DNS | 8.8.8.8 (Google Public DNS) |
| MAC Address | 02:fc:00:00:00:01 |
| IPv6 | Disabled at kernel level |

## Firecracker microVM Details

**Boot Command Line:**
```
console=ttyS0 reboot=k panic=1 nomodule random.trust_cpu=1 ipv6.disable=1 
swiotlb=noforce rdinit=/process_api init_on_free=1 
-- --firecracker-init --addr 0.0.0.0:2024 --max-ws-buffer-size 32768 --block-local-connections
```

**Key Indicators:**
- `rdinit=/process_api` - Custom init process
- `--firecracker-init` - Firecracker init mode
- `--block-local-connections` - Security isolation
- `init_on_free=1` - Memory scrubbing for security
- virtio block devices (vda, vdb, vdc, vdd, vde)

## Mounted Filesystems

| Mount Point | Device | Type | Purpose |
|-------------|--------|------|---------|
| / | /dev/vda | ext4 | Root filesystem |
| /opt/claude-code | /dev/vdb | squashfs | Claude Code binary (61.3 MB, read-only) |
| /opt/env-runner | /dev/vdc | squashfs | Environment manager (17.9 MB, read-only) |
| /mnt/skills/public | /dev/vdd | squashfs | Public skills (656 KB, read-only) |
| /mnt/skills/examples | /dev/vde | squashfs | Example skills (5.3 MB, read-only) |

## Process Hierarchy

```
PID 1: /process_api (Firecracker init)
  └── /bin/sh (session startup)
      └── /usr/local/bin/environment-manager (task orchestration)
          └── claude (Claude Code CLI, Node.js)
              └── /bin/bash (user shell commands)
```

## Security Posture

| Feature | Status |
|---------|--------|
| Running as | root (UID 0) |
| Capabilities | Nearly full (0x000001fffeffffff) |
| Seccomp | Disabled (0) |
| Namespaces | Default (not containerized) |
| Network Isolation | Partial (firecracker network) |

## Installed Runtimes

| Runtime | Version |
|---------|---------|
| Node.js | 22.22.2 |
| Python | 3.11.15 |
| Go | 1.24.7 |
| Rust | 1.94.1 |
| Java (OpenJDK) | 21.0.10 |
| Ruby | 3.3.6 |
| Bun | (installed at ~/.bun) |

## Claude Code Environment Variables (Selected)

| Variable | Value |
|----------|-------|
| CLAUDE_CODE_VERSION | 2.1.42 |
| CLAUDE_CODE_ENTRYPOINT | remote |
| CLAUDE_CODE_REMOTE | true |
| CLAUDE_CODE_ENVIRONMENT_RUNNER_VERSION | release-b5ac58d65-ext |
| CLAUDE_CODE_REMOTE_ENVIRONMENT_TYPE | cloud_default |
| CLAUDE_CODE_USER_EMAIL | mingzhao@gmail.com |
| CLAUDE_CODE_SESSION_ID | a6eac8a1-b7c7-4ff6-a2eb-7b603b8ced1c |
| CLAUDE_CODE_CONTAINER_ID | container_01MNZFqncUimgTBvBCZFhCmR--claude_code_remote--73406a |
| AI_AGENT | claude-code_2-1-146_agent |
| MAX_THINKING_TOKENS | 31999 |
| IS_SANDBOX | yes |
| ANT_IMAGE_TAG | 74306e8bfdefb9f88fc0b5f3d4940d7086b3d3bb |

## Git Configuration

- User: Claude <noreply@anthropic.com>
- Commit signing: SSH (gpg.format=ssh)
- Proxy: local_proxy@127.0.0.1:42605

## Key Observations

1. **Firecracker microVM**: This is NOT a container but a lightweight VM using Firecracker (AWS's microVM technology), providing hardware-level isolation.

2. **Ephemeral Environment**: The VM boots fresh for each session with read-only squashfs images for code/tools and a writable ext4 root.

3. **GCP Infrastructure**: Running on Google Cloud in us-central1 (Iowa) region.

4. **Custom Init**: Uses `process_api` as PID 1 instead of systemd/init, purpose-built for this workload.

5. **Pre-installed Tools**: Comprehensive development environment with multiple language runtimes, build tools (Maven, Gradle), and browsers (Playwright).

6. **Network Isolation**: Limited network tools available, IPv6 disabled, outbound traffic allowed but some restrictions apply.

7. **Git Proxy**: All git operations go through a local proxy for authentication/authorization.

8. **MCP Integration**: Codesign MCP server running on port 36267 with token-based auth.

---

## Why systemd-detect-virt Reports "docker"

The file `/run/systemd/container` is explicitly set to "docker" by the environment, making systemd tools report container mode. However:

- `-v` flag correctly detects KVM (Firecracker uses KVM)
- `-c` flag reads the override file and reports "docker"
- Default behavior prefers container detection over VM detection

This is intentional for compatibility with tools expecting container semantics.
