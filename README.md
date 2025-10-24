# Transparent Political Campaign Finance

A blockchain-based solution for complete transparency in political campaign contributions and expenditures, built with Clarity smart contracts on the Stacks blockchain.

## Overview

This system provides real-time transparency for political campaign finances through two core smart contracts that work together to ensure accountability, regulatory compliance, and public trust in political processes.

## Features

### Campaign Contribution Registry
- **Real-time Contribution Tracking**: Records all campaign contributions with full donor information
- **Donor Verification**: Validates donor identities and eligibility
- **Contribution Limit Monitoring**: Automatically enforces contribution limits per donor and campaign
- **Regulatory Compliance**: Maintains audit trails and generates required compliance reports
- **Privacy Management**: Respects donor privacy preferences while maintaining transparency
- **Foreign Donation Prevention**: Blocks contributions from prohibited foreign sources
- **Corporate Contribution Control**: Manages restrictions on corporate donations

### Campaign Expenditure Transparency Tracker
- **Comprehensive Spending Records**: Documents all campaign expenditures with complete details
- **Vendor Verification**: Validates and tracks all vendors receiving campaign funds
- **Purpose Documentation**: Requires detailed justification for each expense
- **Spending Categorization**: Organizes expenditures by type for easy analysis
- **Spending Limit Compliance**: Monitors adherence to legal spending limits
- **Prohibited Expenditure Detection**: Flags and prevents illegal spending
- **Public Dashboard Integration**: Provides searchable public access to spending data
- **Automated Regulatory Filings**: Generates and submits required reports to election commissions

## Benefits

- **Increased Public Trust**: Full transparency in campaign finances
- **Regulatory Compliance**: Automated compliance with campaign finance laws
- **Voter Awareness**: Easy access to contribution and spending information
- **Conflict of Interest Disclosure**: Clear visibility into potential conflicts
- **Immutable Record**: Blockchain-based permanent audit trail
- **Real-time Reporting**: Instant access to current campaign finance data

## Smart Contracts

### 1. Campaign Contribution Registry (`campaign-contribution-registry.clar`)
Manages all incoming campaign contributions with comprehensive tracking and compliance features.

### 2. Campaign Expenditure Transparency Tracker (`campaign-expenditure-transparency-tracker.clar`)
Handles all campaign spending with detailed categorization and public transparency.

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone https://github.com/InesPetit445/transparent-political-campaign-finance.git

# Navigate to project directory
cd transparent-political-campaign-finance

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Testing

Run the test suite to verify contract functionality:

```bash
clarinet test
```

## Deployment

Deploy contracts to testnet or mainnet using Clarinet deployment plans in the `settings/` directory.

## Contributing

Contributions are welcome! Please ensure all tests pass and contracts are properly formatted before submitting pull requests.

## License

MIT License

## Contact

For questions or support, please open an issue in the GitHub repository.

## Roadmap

- Integration with election commission databases
- Mobile application for donor and public access
- Advanced analytics dashboard
- Multi-jurisdiction support
- API for third-party integrations
