# 🚀 On-Chain Service Marketplace

A decentralized freelance gigs platform built on Stacks blockchain using Clarity smart contracts. Connect service providers with clients in a trustless, transparent environment! 💼✨

## 🌟 Features

- 👷 **Service Provider Profiles**: Create detailed profiles with skills and portfolio
- 📋 **Service Listings**: Post gigs with pricing and delivery timelines
- 🤝 **Secure Hiring**: Hire services with built-in escrow protection
- 💰 **Automatic Payments**: STX payments released upon job completion
- ⭐ **Rating System**: Review and rate completed services
- 🛡️ **Dispute Resolution**: Admin-mediated dispute handling
- 💸 **Platform Fees**: Configurable fee structure for sustainability

## 🛠️ Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing

### Installation

1. **Clone the repository**
```bash
git clone <repository-url>
cd On-Chain-Service-Marketplace--e.g.--Freelance-Gigs-
```

2. **Install dependencies**
```bash
npm install
```

3. **Run tests**
```bash
clarinet test
```

4. **Deploy locally**
```bash
clarinet integrate
```

## 📖 Usage Guide

### For Service Providers 👨‍💻

#### 1. Create Provider Profile
```clarity
(contract-call? .on-chain-service-marketplace create-provider-profile 
  "John Developer" 
  "Full-stack developer with 5 years experience" 
  "JavaScript,React,Node.js,Clarity")
```

#### 2. List a Service
```clarity
(contract-call? .on-chain-service-marketplace create-service
  "Custom Web Application"
  "Build responsive web app with React and Node.js backend"
  "Web Development"
  u1000000  ;; Price in microSTX (1 STX)
  u144)     ;; Delivery time in blocks (~24 hours)
```

#### 3. Update Service Availability
```clarity
(contract-call? .on-chain-service-marketplace update-service-status u1 false)
```

#### 4. Complete a Job
```clarity
(contract-call? .on-chain-service-marketplace complete-job u1)
```

### For Clients 🛒

#### 1. Hire a Service Provider
```clarity
(contract-call? .on-chain-service-marketplace hire-service u1)
```

#### 2. Approve Completed Work
```clarity
(contract-call? .on-chain-service-marketplace approve-completion u1)
```

#### 3. Submit Review
```clarity
(contract-call? .on-chain-service-marketplace submit-review 
  u1 
  u5 
  "Excellent work, delivered on time!")
```

### Dispute Handling ⚖️

#### File a Dispute
```clarity
(contract-call? .on-chain-service-marketplace dispute-job u1)
```

#### Admin Resolution (Contract Owner Only)
```clarity
(contract-call? .on-chain-service-marketplace resolve-dispute u1 true)  ;; true = favor client
```

## 🔍 Read-Only Functions

### Get Service Details
```clarity
(contract-call? .on-chain-service-marketplace get-service u1)
```

### Get Job Information
```clarity
(contract-call? .on-chain-service-marketplace get-job u1)
```

### Get Provider Profile
```clarity
(contract-call? .on-chain-service-marketplace get-provider-profile 'SP1ABC...)
```

### Check Balance
```clarity
(contract-call? .on-chain-service-marketplace get-balance 'SP1ABC...)
```

## 💡 Smart Contract Architecture

### Data Structures

- **🏪 Services**: Service listings with provider info, pricing, and ratings
- **💼 Jobs**: Active/completed work contracts with escrow
- **👤 Provider Profiles**: Professional profiles with earnings history
- **⭐ Reviews**: Customer feedback and ratings
- **💰 Balances**: User balance tracking

### Job Lifecycle

1. **📝 Created**: Client hires service, funds go to escrow
2. **🔄 In Progress**: Provider works on deliverables
3. **✅ Completed**: Provider marks job as complete
4. **💳 Paid**: Client approves and releases payment
5. **⚖️ Disputed**: Either party can dispute (optional)
6. **🏁 Resolved**: Admin resolves disputes

## 🔒 Security Features

- **Escrow Protection**: Funds held safely until job completion
- **Role-based Access**: Only authorized users can perform specific actions
- **Dispute Resolution**: Fair mediation system for conflicts
- **Input Validation**: Comprehensive error checking and validation

## 🏗️ Development

### Project Structure
```
├── contracts/
│   └── on-chain-service-marketplace.clar
├── tests/
├── settings/
├── Clarinet.toml
└── README.md
```

### Testing
Run the test suite:
```bash
clarinet test
```

### Error Codes
- `u100`: Unauthorized access
- `u101`: Service not found
- `u102`: Invalid amount
- `u103`: Service not available
- `u104`: Job not found
- `u105`: Not service provider
- `u106`: Not client
- `u107`: Invalid status
- `u108`: Already exists
- `u109`: Payment failed

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

MIT License - build something amazing! 🚀

## 🆘 Support

Need help? Open an issue or reach out to the community!

---

Built with ❤️ on Stacks blockchain
