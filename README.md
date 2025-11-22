# Clarity Thrift Savings Cooperative

A blockchain-based digitalized thrift contribution system (ajo/esusu) built on the Stacks blockchain using Clarity smart contracts. This system powers rotating savings, group loans, and transparent payouts for cooperative savings groups.

## Overview

The Clarity Thrift Savings Cooperative implements a traditional rotating savings and credit association (ROSCA) system on the blockchain, providing:

- **Transparent Contribution Tracking**: All member contributions are recorded immutably on-chain
- **Rotating Payouts**: Automated distribution of collected funds to members in rotation
- **Group Loan System**: Members can request and receive loans backed by their contribution history
- **Credit Scoring**: Built-in member scoring system based on participation and payment history
- **Penalty Management**: Automated penalties for missed contributions or late payments
- **Democratic Governance**: Member voting on loan requests and major decisions

## Key Features

### Contribution Cycles
- Fixed-amount periodic contributions from all members
- Automated cycle management with start/end dates
- Rotating beneficiary system for fair distribution
- Real-time contribution status tracking

### Loan Management
- Member loan requests with collateral requirements
- Group voting mechanism for loan approval
- Interest calculation and repayment tracking
- Penalty system for defaults

### Member Scoring
- Dynamic credit score based on participation
- Contribution consistency tracking
- Loan repayment history
- Penalty impact on member standing

### Security & Transparency
- All transactions recorded on-chain
- Immutable contribution history
- Transparent fund allocation
- No central authority control

## Smart Contracts

### contribution-cycle-manager.clar
The core contract handling:
- Contribution round initialization and management
- Payout distribution to rotating beneficiaries
- Loan request processing and approval
- Member credit scoring and reputation
- Penalty logic for missed payments
- Member registration and status tracking

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest

## Project Structure

```
clarity-thrift-savings-coop/
├── contracts/          # Clarity smart contracts (.clar files)
├── tests/             # Contract test files
├── settings/          # Network configuration (Mainnet, Testnet, Devnet)
├── Clarinet.toml      # Project configuration
├── package.json       # Node.js dependencies
└── README.md         # This file
```

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd clarity-thrift-savings-coop
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage

### For Members
1. Join the cooperative by registering as a member
2. Make regular contributions according to cycle schedule
3. Receive payouts when it's your turn in rotation
4. Request loans backed by your contribution history
5. Vote on loan requests from other members

### For Administrators
1. Initialize new contribution cycles
2. Monitor member participation
3. Process payout distributions
4. Manage penalties and defaults

## Development

### Running Tests
```bash
clarinet test
npm test
```

### Checking Contract Syntax
```bash
clarinet check
```

### Deploying Contracts
Follow the [Clarinet deployment guide](https://docs.hiro.so/clarinet/how-to-guides/how-to-deploy-with-clarinet) for network deployment.

## Security Considerations

- All contributions are locked until payout eligibility
- Multi-signature requirements for large withdrawals
- Time-locked operations prevent premature fund access
- Member reputation system deters bad actors
- Transparent audit trail for all transactions

## Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and clarinet check
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions or issues, please open an issue on the GitHub repository.

## Acknowledgments

Built with Clarity for the Stacks blockchain ecosystem, bringing traditional community savings systems to Web3.
