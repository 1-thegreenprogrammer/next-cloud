#!/bin/bash

# Nextcloud Kubernetes Installation Script
# This script deploys Nextcloud on Kubernetes using the provided manifests

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if kubectl is available
check_kubectl() {
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed. Please install kubectl first."
        print_status "Visit: https://kubernetes.io/docs/tasks/tools/install-kubectl/"
        exit 1
    fi
    
    # Check if cluster is accessible
    if ! kubectl cluster-info &> /dev/null; then
        print_error "Cannot connect to Kubernetes cluster. Please check your kubeconfig."
        exit 1
    fi
    
    print_status "kubectl is available and cluster is accessible"
}

# Generate secure passwords
generate_passwords() {
    print_status "Generating secure passwords..."
    
    # Generate random passwords
    POSTGRES_PASSWORD=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
    ADMIN_PASSWORD=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
    
    # Encode to base64 for Kubernetes secrets
    POSTGRES_PASSWORD_B64=$(echo -n "$POSTGRES_PASSWORD" | base64)
    ADMIN_PASSWORD_B64=$(echo -n "$ADMIN_PASSWORD" | base64)
    
    print_status "Passwords generated successfully"
    print_warning "PostgreSQL Password: $POSTGRES_PASSWORD"
    print_warning "Nextcloud Admin Password: $ADMIN_PASSWORD"
    print_warning "Save these passwords securely!"
    echo
}

# Update secrets file
update_secrets() {
    print_status "Updating Kubernetes secrets..."
    
    # Create temporary secrets file
    sed "s/postgres-password: .*/postgres-password: $POSTGRES_PASSWORD_B64/" k8s/secret.yaml > k8s/secret.yaml.tmp
    sed -i.tmp "s/nextcloud-admin-password: .*/nextcloud-admin-password: $ADMIN_PASSWORD_B64/" k8s/secret.yaml.tmp
    mv k8s/secret.yaml.tmp k8s/secret.yaml
    
    print_status "Secrets updated successfully"
}

# Get user configuration
get_configuration() {
    print_status "Configuring Nextcloud deployment..."
    
    # Get trusted domains
    read -p "Enter trusted domains (comma-separated, default: localhost,127.0.0.1): " TRUSTED_DOMAINS
    TRUSTED_DOMAINS=${TRUSTED_DOMAINS:-"localhost,127.0.0.1"}
    
    # Get ingress host
    read -p "Enter ingress host (default: nextcloud.local): " INGRESS_HOST
    INGRESS_HOST=${INGRESS_HOST:-"nextcloud.local"}
    
    # Update configmap
    sed -i.tmp "s/NEXTCLOUD_TRUSTED_DOMAINS: .*/NEXTCLOUD_TRUSTED_DOMAINS: \"$TRUSTED_DOMAINS\"/" k8s/configmap.yaml
    rm k8s/configmap.yaml.tmp
    
    # Update ingress
    sed -i.tmp "s/host: .*/host: $INGRESS_HOST/" k8s/ingress.yaml
    rm k8s/ingress.yaml.tmp
    
    print_status "Configuration updated"
    print_status "Trusted domains: $TRUSTED_DOMAINS"
    print_status "Ingress host: $INGRESS_HOST"
    echo
}

# Deploy to Kubernetes
deploy_k8s() {
    print_status "Deploying Nextcloud to Kubernetes..."
    
    # Apply manifests in order
    kubectl apply -f k8s/namespace.yaml
    kubectl apply -f k8s/configmap.yaml
    kubectl apply -f k8s/secret.yaml
    kubectl apply -f k8s/postgres-pvc.yaml
    kubectl apply -f k8s/nextcloud-pvc.yaml
    kubectl apply -f k8s/postgres-service.yaml
    kubectl apply -f k8s/redis-service.yaml
    kubectl apply -f k8s/nextcloud-service.yaml
    kubectl apply -f k8s/postgres-deployment.yaml
    kubectl apply -f k8s/redis-deployment.yaml
    kubectl apply -f k8s/nextcloud-deployment.yaml
    kubectl apply -f k8s/ingress.yaml
    
    print_status "All manifests applied successfully"
}

# Wait for deployment
wait_for_deployment() {
    print_status "Waiting for pods to be ready..."
    
    # Wait for all deployments to be ready
    kubectl wait --for=condition=available --timeout=300s deployment/postgres -n nextcloud
    kubectl wait --for=condition=available --timeout=300s deployment/redis -n nextcloud
    kubectl wait --for=condition=available --timeout=300s deployment/nextcloud -n nextcloud
    
    print_status "All deployments are ready"
}

# Show status and access information
show_status() {
    print_status "Deployment completed successfully!"
    echo
    
    print_status "Pods in nextcloud namespace:"
    kubectl get pods -n nextcloud
    echo
    
    print_status "Services in nextcloud namespace:"
    kubectl get services -n nextcloud
    echo
    
    print_status "Access Information:"
    print_status "- Nextcloud will be available at: http://$INGRESS_HOST"
    print_status "- Or via LoadBalancer (if available):"
    kubectl get service nextcloud-service -n nextcloud -o wide
    echo
    
    print_warning "Use the following credentials for initial setup:"
    print_warning "- Admin Password: $ADMIN_PASSWORD"
    print_warning "- Database Password: $POSTGRES_PASSWORD"
    echo
}

# Cleanup function
cleanup() {
    print_status "To cleanup the deployment, run:"
    echo "kubectl delete namespace nextcloud"
}

# Main installation flow
main() {
    print_status "Starting Nextcloud Kubernetes installation..."
    
    # Check prerequisites
    check_kubectl
    
    # Generate passwords
    generate_passwords
    
    # Get user configuration
    get_configuration
    
    # Update secrets
    update_secrets
    
    # Deploy to Kubernetes
    deploy_k8s
    
    # Wait for deployment
    wait_for_deployment
    
    # Show status
    show_status
    
    # Show cleanup info
    cleanup
}

# Run main function
main "$@"
