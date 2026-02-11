
RideChain is a decentralized taxi licensing and driver verification system built on the Stacks blockchain using Clarity smart contracts. The system provides a transparent, immutable way to manage taxi driver licenses, verify legal drivers, and maintain driver records on-chain.

## Core Features

### Driver Management
- **License Registration**: Drivers can register for taxi licenses with required documentation
- **Identity Verification**: Comprehensive verification system for driver credentials
- **License Status Tracking**: Real-time monitoring of active, expired, and suspended licenses
- **Driver Profiles**: On-chain storage of driver information and ratings

### Licensing System
- **License Issuance**: Automated license generation upon successful verification
- **Renewal Process**: Streamlined license renewal workflow
- **Suspension/Revocation**: Administrative controls for license management
- **Compliance Tracking**: Monitor regulatory compliance and requirements

### Verification Features
- **Legal Driver Verification**: Public API to verify if a driver is legally authorized
- **Real-time Status Check**: Instant verification of current license status
- **Background Checks**: Integration points for background verification
- **Document Validation**: Secure storage and validation of required documents

## Smart Contract Architecture

The system consists of a single main contract:

- **`taxi-licensing.clar`**: Core licensing and verification functionality

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Built-in Clarinet testing suite

## Getting Started

### Prerequisites
- Node.js (v16 or higher)
- Clarinet CLI
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd ridechain
```

2. Install dependencies:
```bash
npm install
```

3. Check contracts:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Deployment

1. Configure deployment settings in `settings/` directory
2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

## Usage Examples

### Register a Driver
```clarity
(contract-call? .taxi-licensing register-driver 
  "John Doe" 
  "DL123456789" 
  "john@example.com" 
  "123-456-7890")
```

### Verify a Driver
```clarity
(contract-call? .taxi-licensing verify-driver-status 'SP123...ABC)
```

### Issue License
```clarity
(contract-call? .taxi-licensing issue-license 'SP123...ABC u30)
```

## Data Structures

### Driver Profile
- Principal (wallet address)
- Full name
- Driver license number
- Contact information
- Registration date
- License status
- Rating score

### License Record
- License ID
- Driver principal
- Issue date
- Expiration date
- Status (active/expired/suspended)
- License type

## Security Features

- **Access Control**: Role-based permissions for administrative functions
- **Data Integrity**: Immutable record keeping on blockchain
- **Privacy Protection**: Minimal personal data exposure
- **Fraud Prevention**: Cryptographic verification of licenses

## Regulatory Compliance

The system is designed to support various regulatory requirements:
- Government licensing standards
- Background check requirements
- Insurance verification
- Vehicle inspection records

## API Endpoints

### Public Functions
- `verify-driver-status(driver principal)`
- `get-driver-info(driver principal)`
- `check-license-validity(license-id uint)`

### Administrative Functions
- `register-driver(...)`
- `issue-license(...)`
- `suspend-license(...)`
- `renew-license(...)`

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Run `clarinet check` to validate contracts
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Create an issue on GitHub
- Contact the development team
- Check the documentation

## Roadmap

- [ ] Multi-jurisdiction support
- [ ] Integration with vehicle registration
- [ ] Mobile app development
- [ ] Insurance verification
- [ ] Payment processing integration

---

**RideChain** - Making taxi licensing transparent, secure, and efficient through blockchain technology.