#!/bin/bash
set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "========================================="
echo "Dispute & Fraud Status Tracker Installer"
echo "========================================="
echo ""

# Detect OS
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    OS="linux"
elif [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
else
    echo -e "${RED}Unsupported OS${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Detected OS: $OS${NC}"

# Check for Docker
if command -v docker &> /dev/null; then
    echo -e "${GREEN}✓ Docker found - using Docker installation${NC}"
    
    # Docker installation
    mkdir -p ~/dispute-tracker-data
    docker pull disputetracker/dispute-tracker:latest
    docker run -d \
      --name dispute-tracker \
      -p 3001:3001 \
      -p 8080:8080 \
      -v ~/dispute-tracker-data:/app/database \
      --restart unless-stopped \
      disputetracker/dispute-tracker:latest
    
    echo -e "${GREEN}✅ Docker installation complete!${NC}"
    
else
    echo -e "${YELLOW}⚠ Docker not found - using native installation${NC}"
    
    # Native installation
    INSTALL_DIR="/opt/dispute-tracker"
    sudo mkdir -p $INSTALL_DIR
    sudo cp -r ./* $INSTALL_DIR/
    
    # Install Node.js if needed
    if ! command -v node &> /dev/null; then
        echo -e "${YELLOW}Installing Node.js...${NC}"
        curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
        sudo apt-get install -y nodejs
    fi
    
    # Install Python if needed
    if ! command -v python3 &> /dev/null; then
        sudo apt-get install -y python3
    fi
    
    # Install dependencies
    cd $INSTALL_DIR
    sudo npm install --production
    
    # Create systemd service
    sudo tee /etc/systemd/system/dispute-tracker.service > /dev/null << SERVICE_EOF
[Unit]
Description=Dispute Tracker API
After=network.target

[Service]
Type=simple
User=nobody
Group=nogroup
WorkingDirectory=$INSTALL_DIR
ExecStart=/usr/bin/node api/server-simple.js
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
SERVICE_EOF

    # Start services
    sudo systemctl daemon-reload
    sudo systemctl enable dispute-tracker
    sudo systemctl start dispute-tracker
    
    # Start web server
    cd $INSTALL_DIR
    sudo python3 -m http.server 8080 --directory web &
    
    echo -e "${GREEN}✅ Native installation complete!${NC}"
fi

echo ""
echo "========================================="
echo -e "${GREEN}🎉 Installation Complete!${NC}"
echo "========================================="
echo ""
echo "Access your Dispute Tracker at:"
echo "   http://localhost:8080"
echo ""
echo "Admin Dashboard:"
echo "   http://localhost:8080/admin-simple.html"
echo ""
echo "Login credentials:"
echo "   Email: csr@bank.com"
echo "   Password: password123"
echo ""
echo "Data stored at: ~/dispute-tracker-data/"
echo "========================================="
