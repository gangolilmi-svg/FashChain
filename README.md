# FashChain - Tokenized Fashion Ownership System

FashChain is a blockchain-based luxury fashion item tracking and authentication system built on the Stacks blockchain using Clarity smart contracts. This system enables the tokenization of luxury fashion goods, providing transparent ownership tracking, authenticity verification, and secure transfer of ownership.

## 🎯 Overview

FashChain addresses the growing problem of counterfeit luxury goods by creating an immutable record of authentic items from manufacturing to final ownership. Each luxury item is registered as a unique token with comprehensive metadata, ownership history, and authenticity certification.

## ✨ Key Features

### Fashion Item Registry
- **Unique Item Registration**: Each luxury fashion item receives a unique token ID
- **Comprehensive Metadata**: Brand, model, serial number, manufacturing date, materials, and more
- **Ownership Tracking**: Complete chain of ownership from manufacturer to current owner
- **Transfer Management**: Secure ownership transfers with proper validation

### Authentication System  
- **Manufacturer Verification**: Only authorized manufacturers can create items
- **Authenticity Certification**: Professional authenticators can verify items
- **Certificate Management**: Issue, revoke, and manage authenticity certificates
- **Brand Authorization**: Manage authorized brands and their representatives

## 🏗️ Architecture

The system consists of two main smart contracts:

### 1. Fashion Registry Contract (`fashion-registry.clar`)
- Core item registration and ownership management
- Handles item creation, transfers, and metadata storage
- Manages ownership history and current status
- Provides query functions for item details

### 2. Authentication Contract (`authentication.clar`)
- Manages manufacturer and authenticator permissions
- Handles authenticity certificate issuance
- Tracks certificate validity and revocation
- Manages brand authorization system

## 🔧 Smart Contract Functions

### Fashion Registry Functions
- `register-item`: Register a new luxury fashion item
- `transfer-ownership`: Transfer item to new owner
- `update-item-status`: Update item condition/status
- `get-item-details`: Retrieve comprehensive item information
- `get-ownership-history`: View complete ownership chain

### Authentication Functions
- `authorize-manufacturer`: Add authorized manufacturer
- `issue-certificate`: Issue authenticity certificate
- `revoke-certificate`: Revoke invalid certificate
- `verify-authenticity`: Check item authenticity status
- `get-certificate-details`: Retrieve certificate information

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing)
- Basic understanding of Clarity smart contracts

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd FashChain

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Deployment
```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## 📊 Data Structures

### Fashion Item
```clarity
{
  id: uint,
  brand: (string-ascii 100),
  model: (string-ascii 100),
  serial-number: (string-ascii 50),
  category: (string-ascii 50),
  material: (string-ascii 200),
  color: (string-ascii 50),
  size: (string-ascii 20),
  manufacturing-date: uint,
  retail-price: uint,
  current-owner: principal,
  original-owner: principal,
  status: (string-ascii 20),
  is-authentic: bool,
  registration-date: uint
}
```

### Authentication Certificate
```clarity
{
  certificate-id: uint,
  item-id: uint,
  authenticator: principal,
  issue-date: uint,
  expiry-date: (optional uint),
  is-valid: bool,
  certificate-type: (string-ascii 50),
  notes: (string-ascii 500)
}
```

## 🔐 Security Features

- **Access Control**: Role-based permissions for manufacturers and authenticators
- **Ownership Validation**: Secure ownership verification before transfers
- **Certificate Integrity**: Immutable certificate records with revocation capabilities
- **Fraud Prevention**: Duplicate registration protection and authenticity tracking

## 🎯 Use Cases

1. **Luxury Brand Protection**: Brands can register authentic items and track them
2. **Resale Market Verification**: Buyers can verify authenticity before purchase
3. **Insurance Claims**: Immutable ownership records for insurance purposes
4. **Collector Authentication**: Collectors can prove ownership and authenticity
5. **Anti-Counterfeiting**: Combat fake goods with blockchain verification

## 📈 Benefits

- **Transparency**: Complete ownership and authenticity history
- **Trust**: Blockchain-based verification reduces fraud
- **Efficiency**: Streamlined authentication process
- **Liquidity**: Easier resale with proven authenticity
- **Brand Protection**: Helps luxury brands combat counterfeiting

## 🔮 Future Enhancements

- Integration with IoT devices for real-time tracking
- Mobile app for easy verification and transfers
- Marketplace integration for seamless trading
- Insurance protocol integration
- Cross-chain compatibility

## 📋 Testing

Run the test suite to ensure everything works correctly:

```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Console testing
clarinet console
```

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 📞 Support

For support and questions:
- Create an issue in the GitHub repository
- Contact the development team

---

**FashChain** - Securing luxury fashion through blockchain technology 🔗✨