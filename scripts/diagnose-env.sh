#!/bin/bash
# diagnose-env.sh - Comprehensive OS and Network Environment Diagnostic Script
# For brickhammer integration test framework

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_header() {
    echo -e "\n${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}\n"
}

print_section() {
    echo -e "\n${YELLOW}--- $1 ---${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "  $1"
}

# ============================================================================
# OS INFORMATION
# ============================================================================
check_os_info() {
    print_header "OS INFORMATION"

    print_section "Basic OS Info"
    print_info "Hostname: $(hostname 2>/dev/null || echo 'N/A')"
    print_info "Kernel: $(uname -r 2>/dev/null || echo 'N/A')"
    print_info "Architecture: $(uname -m 2>/dev/null || echo 'N/A')"
    print_info "OS Type: $(uname -s 2>/dev/null || echo 'N/A')"

    print_section "Distribution Info"
    if [ -f /etc/os-release ]; then
        cat /etc/os-release | grep -E "^(NAME|VERSION|ID|PRETTY_NAME)=" | while read line; do
            print_info "$line"
        done
    elif [ -f /etc/redhat-release ]; then
        print_info "$(cat /etc/redhat-release)"
    elif [ -f /etc/debian_version ]; then
        print_info "Debian version: $(cat /etc/debian_version)"
    else
        print_warning "Could not determine distribution"
    fi

    print_section "System Resources"
    print_info "CPUs: $(nproc 2>/dev/null || grep -c processor /proc/cpuinfo 2>/dev/null || echo 'N/A')"

    if [ -f /proc/meminfo ]; then
        total_mem=$(grep MemTotal /proc/meminfo | awk '{print $2}')
        free_mem=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
        print_info "Total Memory: $((total_mem / 1024)) MB"
        print_info "Available Memory: $((free_mem / 1024)) MB"
    fi

    print_info "Disk Usage:"
    df -h / 2>/dev/null | tail -1 | awk '{print "  Root filesystem: " $3 " used / " $2 " total (" $5 " used)"}'

    print_section "Process Info"
    print_info "Current User: $(whoami 2>/dev/null || echo 'N/A')"
    print_info "User ID: $(id -u 2>/dev/null || echo 'N/A')"
    print_info "Group ID: $(id -g 2>/dev/null || echo 'N/A')"
    print_info "Groups: $(id -Gn 2>/dev/null || echo 'N/A')"
    print_info "Shell: ${SHELL:-N/A}"
    print_info "PID: $$"
    print_info "PPID: $PPID"

    print_section "Environment Variables (Selected)"
    for var in HOME PATH PWD TERM LANG USER SHELL; do
        val=$(eval echo \$$var 2>/dev/null)
        if [ -n "$val" ]; then
            print_info "$var=$val"
        fi
    done
}

# ============================================================================
# NETWORK INFORMATION
# ============================================================================
check_network_info() {
    print_header "NETWORK INFORMATION"

    print_section "Network Interfaces"
    if command -v ip &> /dev/null; then
        ip addr show 2>/dev/null | grep -E "^[0-9]+:|inet " | while read line; do
            print_info "$line"
        done
    elif command -v ifconfig &> /dev/null; then
        ifconfig 2>/dev/null | grep -E "^[a-z]|inet " | while read line; do
            print_info "$line"
        done
    else
        print_warning "Neither 'ip' nor 'ifconfig' available"
    fi

    print_section "Routing Table"
    if command -v ip &> /dev/null; then
        ip route show 2>/dev/null | while read line; do
            print_info "$line"
        done
    elif command -v route &> /dev/null; then
        route -n 2>/dev/null | while read line; do
            print_info "$line"
        done
    else
        print_warning "Neither 'ip route' nor 'route' available"
    fi

    print_section "DNS Configuration"
    if [ -f /etc/resolv.conf ]; then
        grep -v "^#" /etc/resolv.conf | grep -v "^$" | while read line; do
            print_info "$line"
        done
    else
        print_warning "/etc/resolv.conf not found"
    fi

    print_section "Hostname Resolution"
    print_info "Hostname: $(hostname 2>/dev/null || echo 'N/A')"
    print_info "FQDN: $(hostname -f 2>/dev/null || echo 'N/A')"
    if [ -f /etc/hosts ]; then
        print_info "/etc/hosts entries:"
        grep -v "^#" /etc/hosts | grep -v "^$" | head -10 | while read line; do
            print_info "  $line"
        done
    fi

    print_section "Network Connectivity Tests"
    # Test DNS resolution
    if command -v nslookup &> /dev/null; then
        if nslookup google.com &> /dev/null; then
            print_success "DNS resolution: Working (google.com resolved)"
        else
            print_error "DNS resolution: Failed"
        fi
    elif command -v host &> /dev/null; then
        if host google.com &> /dev/null; then
            print_success "DNS resolution: Working (google.com resolved)"
        else
            print_error "DNS resolution: Failed"
        fi
    elif command -v getent &> /dev/null; then
        if getent hosts google.com &> /dev/null; then
            print_success "DNS resolution: Working (google.com resolved)"
        else
            print_error "DNS resolution: Failed"
        fi
    else
        print_warning "No DNS lookup tools available"
    fi

    # Test internet connectivity
    if command -v curl &> /dev/null; then
        if curl -s --connect-timeout 5 https://www.google.com > /dev/null 2>&1; then
            print_success "Internet connectivity: Working (HTTPS)"
        elif curl -s --connect-timeout 5 http://www.google.com > /dev/null 2>&1; then
            print_success "Internet connectivity: Working (HTTP only)"
        else
            print_error "Internet connectivity: Failed"
        fi
    elif command -v wget &> /dev/null; then
        if wget -q --spider --timeout=5 https://www.google.com 2>/dev/null; then
            print_success "Internet connectivity: Working"
        else
            print_error "Internet connectivity: Failed"
        fi
    else
        print_warning "Neither curl nor wget available for connectivity test"
    fi

    print_section "Listening Ports"
    if command -v ss &> /dev/null; then
        ss -tlnp 2>/dev/null | head -15 | while read line; do
            print_info "$line"
        done
    elif command -v netstat &> /dev/null; then
        netstat -tlnp 2>/dev/null | head -15 | while read line; do
            print_info "$line"
        done
    else
        print_warning "Neither 'ss' nor 'netstat' available"
    fi
}

# ============================================================================
# CONTAINER/VIRTUALIZATION DETECTION
# ============================================================================
check_container_info() {
    print_header "CONTAINER/VIRTUALIZATION DETECTION"

    IS_CONTAINER=false
    IS_KUBERNETES=false
    IS_DOCKER=false

    print_section "Container Detection"

    # Check for Docker
    if [ -f /.dockerenv ]; then
        print_success "Docker container detected (/.dockerenv exists)"
        IS_CONTAINER=true
        IS_DOCKER=true
    fi

    # Check cgroup for container hints
    if [ -f /proc/1/cgroup ]; then
        if grep -qE "(docker|kubepods|containerd)" /proc/1/cgroup 2>/dev/null; then
            print_success "Container detected via cgroup"
            IS_CONTAINER=true
            if grep -q "kubepods" /proc/1/cgroup 2>/dev/null; then
                IS_KUBERNETES=true
            fi
        fi
    fi

    # Check for container runtime
    if [ -f /run/.containerenv ]; then
        print_success "Podman container detected"
        IS_CONTAINER=true
    fi

    # Check for Kubernetes specific indicators
    if [ -n "$KUBERNETES_SERVICE_HOST" ]; then
        print_success "Kubernetes environment detected (KUBERNETES_SERVICE_HOST set)"
        IS_KUBERNETES=true
        IS_CONTAINER=true
    fi

    if [ -f /var/run/secrets/kubernetes.io/serviceaccount/token ]; then
        print_success "Kubernetes service account detected"
        IS_KUBERNETES=true
        IS_CONTAINER=true
    fi

    if [ "$IS_CONTAINER" = false ]; then
        print_info "No container environment detected - likely running on host"
    fi

    print_section "Virtualization Detection"
    if command -v systemd-detect-virt &> /dev/null; then
        virt_type=$(systemd-detect-virt 2>/dev/null || echo "none")
        print_info "Virtualization type: $virt_type"
    fi

    # Check DMI info if available
    if [ -f /sys/class/dmi/id/product_name ]; then
        print_info "Product name: $(cat /sys/class/dmi/id/product_name 2>/dev/null || echo 'N/A')"
    fi
    if [ -f /sys/class/dmi/id/sys_vendor ]; then
        print_info "Vendor: $(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo 'N/A')"
    fi

    # Export for use in kubernetes check
    export IS_KUBERNETES
}

# ============================================================================
# KUBERNETES SPECIFIC CHECKS
# ============================================================================
check_kubernetes() {
    print_header "KUBERNETES ENVIRONMENT"

    if [ "$IS_KUBERNETES" != "true" ]; then
        print_warning "Not running in Kubernetes - skipping K8s checks"
        return
    fi

    print_success "Running in Kubernetes environment"

    print_section "Kubernetes Environment Variables"
    env | grep -E "^KUBERNETES_" | while read line; do
        print_info "$line"
    done

    print_section "Service Account Info"
    SA_DIR="/var/run/secrets/kubernetes.io/serviceaccount"
    if [ -d "$SA_DIR" ]; then
        print_info "Service account directory: $SA_DIR"
        if [ -f "$SA_DIR/namespace" ]; then
            print_info "Namespace: $(cat $SA_DIR/namespace)"
        fi
        if [ -f "$SA_DIR/token" ]; then
            print_success "Service account token: Present"
            TOKEN_SIZE=$(wc -c < "$SA_DIR/token")
            print_info "Token size: $TOKEN_SIZE bytes"
        else
            print_warning "Service account token: Not found"
        fi
        if [ -f "$SA_DIR/ca.crt" ]; then
            print_success "CA certificate: Present"
        else
            print_warning "CA certificate: Not found"
        fi
    else
        print_warning "Service account directory not found"
    fi

    print_section "Kubernetes API Server Connectivity"

    KUBE_API_SERVER="${KUBERNETES_SERVICE_HOST:-kubernetes.default.svc}"
    KUBE_API_PORT="${KUBERNETES_SERVICE_PORT:-443}"
    KUBE_API_URL="https://${KUBE_API_SERVER}:${KUBE_API_PORT}"

    print_info "API Server endpoint: $KUBE_API_URL"

    # Test TCP connectivity to API server
    if command -v nc &> /dev/null; then
        if nc -z -w 5 "$KUBE_API_SERVER" "$KUBE_API_PORT" 2>/dev/null; then
            print_success "TCP connectivity to API server: OK"
        else
            print_error "TCP connectivity to API server: Failed"
        fi
    elif command -v timeout &> /dev/null; then
        if timeout 5 bash -c "echo > /dev/tcp/$KUBE_API_SERVER/$KUBE_API_PORT" 2>/dev/null; then
            print_success "TCP connectivity to API server: OK"
        else
            print_error "TCP connectivity to API server: Failed"
        fi
    fi

    # Test HTTPS connectivity to API server
    if command -v curl &> /dev/null; then
        print_section "API Server Health Check"

        # Try with service account token if available
        if [ -f "$SA_DIR/token" ] && [ -f "$SA_DIR/ca.crt" ]; then
            TOKEN=$(cat "$SA_DIR/token")

            # Test /healthz endpoint (usually doesn't require auth)
            HEALTHZ_RESPONSE=$(curl -s --connect-timeout 5 --max-time 10 \
                --cacert "$SA_DIR/ca.crt" \
                "${KUBE_API_URL}/healthz" 2>&1)

            if [ "$HEALTHZ_RESPONSE" = "ok" ]; then
                print_success "API Server /healthz: $HEALTHZ_RESPONSE"
            else
                print_warning "API Server /healthz response: $HEALTHZ_RESPONSE"
            fi

            # Test /livez endpoint
            LIVEZ_RESPONSE=$(curl -s --connect-timeout 5 --max-time 10 \
                --cacert "$SA_DIR/ca.crt" \
                "${KUBE_API_URL}/livez" 2>&1)

            if [ "$LIVEZ_RESPONSE" = "ok" ]; then
                print_success "API Server /livez: $LIVEZ_RESPONSE"
            else
                print_warning "API Server /livez response: $LIVEZ_RESPONSE"
            fi

            # Test /readyz endpoint
            READYZ_RESPONSE=$(curl -s --connect-timeout 5 --max-time 10 \
                --cacert "$SA_DIR/ca.crt" \
                "${KUBE_API_URL}/readyz" 2>&1)

            if [ "$READYZ_RESPONSE" = "ok" ]; then
                print_success "API Server /readyz: $READYZ_RESPONSE"
            else
                print_warning "API Server /readyz response: $READYZ_RESPONSE"
            fi

            # Test authenticated API access
            print_section "Authenticated API Access"
            API_RESPONSE=$(curl -s --connect-timeout 5 --max-time 10 \
                --cacert "$SA_DIR/ca.crt" \
                -H "Authorization: Bearer $TOKEN" \
                "${KUBE_API_URL}/api/v1/namespaces/$(cat $SA_DIR/namespace)/pods?limit=1" 2>&1)

            if echo "$API_RESPONSE" | grep -q '"kind"'; then
                print_success "Authenticated API access: Working"
                print_info "Can list pods in current namespace"
            elif echo "$API_RESPONSE" | grep -q "Forbidden"; then
                print_warning "Authenticated API access: Forbidden (RBAC restriction)"
                print_info "Service account may not have permissions to list pods"
            else
                print_error "Authenticated API access: Failed"
                print_info "Response: $(echo "$API_RESPONSE" | head -c 200)"
            fi

            # Get API server version
            VERSION_RESPONSE=$(curl -s --connect-timeout 5 --max-time 10 \
                --cacert "$SA_DIR/ca.crt" \
                "${KUBE_API_URL}/version" 2>&1)

            if echo "$VERSION_RESPONSE" | grep -q '"gitVersion"'; then
                print_section "Kubernetes Version"
                echo "$VERSION_RESPONSE" | grep -oP '"(major|minor|gitVersion)"\s*:\s*"[^"]*"' | while read line; do
                    print_info "$line"
                done
            fi
        else
            # Try without authentication
            HEALTHZ_RESPONSE=$(curl -sk --connect-timeout 5 --max-time 10 \
                "${KUBE_API_URL}/healthz" 2>&1)

            if [ "$HEALTHZ_RESPONSE" = "ok" ]; then
                print_success "API Server /healthz (insecure): $HEALTHZ_RESPONSE"
            else
                print_warning "API Server /healthz response: $HEALTHZ_RESPONSE"
            fi
        fi
    else
        print_warning "curl not available - cannot test HTTPS connectivity"
    fi

    print_section "Pod Network Info"
    if [ -n "$POD_IP" ]; then
        print_info "Pod IP (from env): $POD_IP"
    fi
    if [ -n "$POD_NAME" ]; then
        print_info "Pod Name (from env): $POD_NAME"
    fi
    if [ -n "$POD_NAMESPACE" ]; then
        print_info "Pod Namespace (from env): $POD_NAMESPACE"
    fi
    if [ -n "$NODE_NAME" ]; then
        print_info "Node Name (from env): $NODE_NAME"
    fi

    # Check for common K8s DNS
    print_section "Kubernetes DNS"
    if command -v nslookup &> /dev/null; then
        if nslookup kubernetes.default.svc.cluster.local &> /dev/null; then
            print_success "K8s DNS resolution: Working"
            nslookup kubernetes.default.svc.cluster.local 2>/dev/null | grep -A1 "Name:" | while read line; do
                print_info "$line"
            done
        else
            print_warning "K8s DNS resolution: Could not resolve kubernetes.default.svc.cluster.local"
        fi
    fi
}

# ============================================================================
# SUMMARY
# ============================================================================
print_summary() {
    print_header "DIAGNOSTIC SUMMARY"

    echo -e "Hostname:       $(hostname 2>/dev/null || echo 'N/A')"
    echo -e "Kernel:         $(uname -r 2>/dev/null || echo 'N/A')"
    echo -e "Architecture:   $(uname -m 2>/dev/null || echo 'N/A')"

    if [ "$IS_CONTAINER" = "true" ]; then
        echo -e "Container:      ${GREEN}Yes${NC}"
        if [ "$IS_KUBERNETES" = "true" ]; then
            echo -e "Kubernetes:     ${GREEN}Yes${NC}"
            echo -e "K8s API Server: ${KUBERNETES_SERVICE_HOST:-N/A}:${KUBERNETES_SERVICE_PORT:-443}"
        else
            echo -e "Kubernetes:     ${YELLOW}No${NC}"
        fi
    else
        echo -e "Container:      ${YELLOW}No (running on host)${NC}"
    fi

    echo ""
    print_info "Diagnostic completed at: $(date)"
}

# ============================================================================
# MAIN
# ============================================================================
main() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║     BRICKHAMMER ENVIRONMENT DIAGNOSTIC TOOL                   ║"
    echo "║     OS, Network, and Kubernetes Environment Checker           ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo "Started at: $(date)"
    echo "Running as: $(whoami)@$(hostname)"

    check_os_info
    check_network_info
    check_container_info
    check_kubernetes
    print_summary
}

# Run main function
main "$@"
