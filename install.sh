#!/bin/bash

# Nextcloud Docker Installation Script
# This script installs Docker, Docker Compose, and deploys Nextcloud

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

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   print_error "This script should not be run as root. Run as regular user with sudo privileges."
   exit 1
fi

# Detect OS
detect_os() {
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if [ -f /etc/debian_version ]; then
            echo "debian"
        elif [ -f /etc/redhat-release ]; then
            echo "redhat"
        elif [ -f /etc/arch-release ]; then
            echo "arch"
        else
            echo "unknown"
        fi
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        echo "macos"
    else
        echo "unknown"
    fi
}

# Install Docker on macOS
install_docker_macos() {
    print_status "Detected macOS"
    print_warning "Docker Desktop for macOS is required"
    print_status "Please download and install Docker Desktop from: https://www.docker.com/products/docker-desktop"
    print_status "After installation, run this script again to continue with Nextcloud setup"
    
    read -p "Press Enter after you have installed Docker Desktop..."
    
    # Check if Docker is available
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not available. Please ensure Docker Desktop is running."
        exit 1
    fi
}

# Install Docker on Debian/Ubuntu
install_docker_debian() {
    print_status "Detected Debian/Ubuntu system"
    
    # Update package index
    print_status "Updating package index..."
    sudo apt update
    
    # Install required packages
    print_status "Installing required packages..."
    sudo apt install -y apt-transport-https ca-certificates curl gnupg lsb-release
    
    # Add Docker's official GPG key
    print_status "Adding Docker GPG key..."
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    
    # Set up the repository
    print_status "Setting up Docker repository..."
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    # Install Docker Engine
    print_status "Installing Docker Engine..."
    sudo apt update
    sudo apt install -y docker-ce docker-ce-cli containerd.io
    
    # Install Docker Compose
    print_status "Installing Docker Compose..."
    sudo apt install -y docker-compose-plugin
    
    # Add user to docker group
    print_status "Adding user to docker group..."
    sudo usermod -aG docker $USER
    
    print_warning "You may need to log out and log back in for group changes to take effect"
}

# Install Docker on RedHat/CentOS
install_docker_redhat() {
    print_status "Detected RedHat/CentOS system"
    
    # Install required packages
    print_status "Installing required packages..."
    sudo yum install -y yum-utils
    
    # Add Docker repository
    print_status "Adding Docker repository..."
    sudo yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
    
    # Install Docker Engine
    print_status "Installing Docker Engine..."
    sudo yum install -y docker-ce docker-ce-cli containerd.io
    
    # Install Docker Compose
    print_status "Installing Docker Compose..."
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
    
    # Start and enable Docker
    print_status "Starting Docker service..."
    sudo systemctl start docker
    sudo systemctl enable docker
    
    # Add user to docker group
    print_status "Adding user to docker group..."
    sudo usermod -aG docker $USER
    
    print_warning "You may need to log out and log back in for group changes to take effect"
}

# Install Docker on Arch Linux
install_docker_arch() {
    print_status "Detected Arch Linux system"
    
    # Install Docker and Docker Compose
    print_status "Installing Docker and Docker Compose..."
    sudo pacman -S --noconfirm docker docker-compose
    
    # Start and enable Docker
    print_status "Starting Docker service..."
    sudo systemctl start docker
    sudo systemctl enable docker
    
    # Add user to docker group
    print_status "Adding user to docker group..."
    sudo usermod -aG docker $USER
    
    print_warning "You may need to log out and log back in for group changes to take effect"
}

# Verify Docker installation
verify_docker() {
    print_status "Verifying Docker installation..."
    
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed or not in PATH"
        exit 1
    fi
    
    if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
        print_error "Docker Compose is not installed"
        exit 1
    fi
    
    # Test Docker
    if ! docker info &> /dev/null; then
        print_error "Docker daemon is not running or user doesn't have permissions"
        print_status "Try: 'sudo systemctl start docker' or 'sudo usermod -aG docker \$USER'"
        exit 1
    fi
    
    print_status "Docker installation verified successfully!"
}

# Generate secure password
generate_password() {
    openssl rand -base64 32 | tr -d "=+/" | cut -c1-25
}

# Get user input for configuration
get_configuration() {
    print_status "Configuring Nextcloud deployment..."
    
    # Generate secure password
    DB_PASSWORD=$(generate_password)
    print_status "Generated secure database password"
    
    # Get trusted domain
    echo
    read -p "Enter your trusted domain or IP address (default: localhost): " TRUSTED_DOMAIN
    TRUSTED_DOMAIN=${TRUSTED_DOMAIN:-localhost}
    print_status "Trusted domain set to: $TRUSTED_DOMAIN"
    
    # Update docker-compose.yaml with generated values
    print_status "Updating docker-compose.yaml with configuration..."
    
    # Create backup of original file
    cp docker-compose.yaml docker-compose.yaml.backup
    
    # Replace placeholders
    sed -i.tmp "s/POSTGRES_PASSWORD= generate a password /POSTGRES_PASSWORD=$DB_PASSWORD/" docker-compose.yaml
    sed -i.tmp "s/NEXTCLOUD_TRUSTED_DOMAINS=put your ip or domaine name here /NEXTCLOUD_TRUSTED_DOMAINS=$TRUSTED_DOMAIN/" docker-compose.yaml
    rm docker-compose.yaml.tmp
    
    print_status "Configuration updated successfully!"
    print_warning "Database password: $DB_PASSWORD"
    print_warning "Save this password securely for future reference"
    echo
}

# Deploy Nextcloud
deploy_nextcloud() {
    print_status "Deploying Nextcloud..."
    
    # Check if docker-compose.yaml exists
    if [ ! -f "docker-compose.yaml" ]; then
        print_error "docker-compose.yaml not found in current directory"
        exit 1
    fi
    
    # Create necessary directories
    print_status "Creating necessary directories..."
    mkdir -p data/postgres data/nextcloud
    
    # Pull latest images
    print_status "Pulling Docker images..."
    docker-compose pull
    
    # Start services
    print_status "Starting Nextcloud services..."
    docker-compose up -d
    
    # Wait for services to be ready
    print_status "Waiting for services to start..."
    sleep 30
    
    # Check service status
    print_status "Checking service status..."
    docker-compose ps
    
    print_status "Nextcloud deployment completed!"
    print_status "Access Nextcloud at: http://localhost:8080"
}

# Main installation flow
main() {
    print_status "Starting Nextcloud Docker installation..."
    
    # Detect OS
    OS=$(detect_os)
    print_status "Detected OS: $OS"
    
    # Install Docker based on OS
    case $OS in
        "macos")
            install_docker_macos
            ;;
        "debian")
            install_docker_debian
            ;;
        "redhat")
            install_docker_redhat
            ;;
        "arch")
            install_docker_arch
            ;;
        *)
            print_error "Unsupported operating system: $OS"
            print_status "Please install Docker manually from https://docs.docker.com/get-docker/"
            exit 1
            ;;
    esac
    
    # Verify Docker installation
    verify_docker
    
    # Get configuration from user
    get_configuration
    
    # Deploy Nextcloud
    deploy_nextcloud
    
    print_status "Installation completed successfully!"
    print_status "Nextcloud is now running at http://localhost:8080"
    print_warning "Don't forget to configure your Nextcloud instance by visiting the URL above"
    print_warning "Your database password has been saved to docker-compose.yaml"
}

# Run main function
main "$@"
