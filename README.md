# 🏦 Dispute & Fraud Status Tracker

A production-ready dispute management system for banks, credit unions, and financial institutions. Track customer disputes from submission to resolution - like a "Domino's Pizza tracker" for bank disputes.

## ✨ Features

- ✅ **Auto-approval** - Disputes under $50 resolved instantly
- ✅ **Customer Portal** - Self-service dispute filing and tracking
- ✅ **Admin Dashboard** - Manage all disputes with status updates
- ✅ **CSR Portal** - Staff file disputes on behalf of customers
- ✅ **Real-time Tracking** - Track disputes by reference number
- ✅ **On-Premises** - All data stays on your infrastructure
- ✅ **No Cloud Dependencies** - Runs entirely locally
- ✅ **Unlimited Disputes** - No artificial limits, only disk space

## 🚀 Quick Install

### Docker (Recommended)
```bash
docker run -d -p 8080:8080 -p 3001:3001 \
  -v dispute-data:/app/database \
  --name dispute-tracker \
  disputetracker/dispute-tracker:latest
```

### Docker Compose
```bash
docker-compose up -d
```

### One-Command Installer (Linux/Mac)
```bash
curl -sSL https://raw.githubusercontent.com/YOUR_USERNAME/dispute-tracker/main/install.sh | sudo bash
```

## 📊 Access Points

| Portal | URL |
|--------|-----|
| Customer Self-Service | http://localhost:8080/customer-self-service.html |
| Admin Dashboard | http://localhost:8080/admin-simple.html |
| CSR Login | http://localhost:8080/login.html |
| API Server | http://localhost:3001 |

## 🔐 Default Login Credentials

| Role | Email | Password |
|------|-------|----------|
| CSR (Customer Service) | csr@bank.com | password123 |
| Admin | admin@bank.com | password123 |
| Compliance | compliance@bank.com | password123 |
