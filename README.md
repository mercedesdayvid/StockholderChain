# StockholderChain

StockholderChain is a digital proxy voting platform for annual meetings and corporate resolutions built on the Stacks blockchain using Clarity smart contracts. This platform enables shareholders to participate in corporate governance through secure, transparent, and efficient digital voting mechanisms.

## Features

- **Shareholder Registry Management**: Register and manage shareholders with their respective share counts
- **Proxy Delegation**: Allow shareholders to delegate their voting power to trusted proxies
- **Proposal Creation**: Create corporate proposals with customizable voting periods
- **Secure Voting**: Cast votes directly or through proxy delegation with fraud prevention
- **Vote Tracking**: Comprehensive tracking of all votes with transparency and auditability
- **Real-time Results**: Live vote tallying with support for For, Against, and Abstain votes
- **Access Control**: Role-based permissions ensuring only authorized actions
- **Share-weighted Voting**: Voting power proportional to shareholding

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 2.0
- **Epoch**: 2.5
- **Contract Version**: 1.0.0
- **Testing Framework**: Vitest with Clarinet SDK

## Installation

### Prerequisites

- [Node.js](https://nodejs.org/) (v16 or higher)
- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- [Stacks CLI](https://docs.stacks.co/docs/cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StockholderChain
```

2. Navigate to the contract directory:
```bash
cd StockholderChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Start development environment:
```bash
clarinet console
```

## Usage Examples

### Initialize Company

```clarity
;; Initialize the company (only contract owner)
(contract-call? .StockholderChain initialize-company "Acme Corporation")
```

### Register Shareholders

```clarity
;; Register a shareholder with 1000 shares
(contract-call? .StockholderChain register-shareholder 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1000)
```

### Delegate Voting Power

```clarity
;; Delegate voting power to a proxy
(contract-call? .StockholderChain delegate-to-proxy 'SP1H1733V5MZ3SZ9XRW9FKYGEZT0JDGEB8Y634C7R)
```

### Create Proposal

```clarity
;; Create a new proposal with 144 block voting period (~24 hours)
(contract-call? .StockholderChain create-proposal
  "Board Member Election"
  "Election of new board member for fiscal year 2024"
  u144)
```

### Cast Vote

```clarity
;; Vote "for" on proposal ID 1
(contract-call? .StockholderChain cast-vote u1 "for")

;; Vote "against" on proposal ID 1
(contract-call? .StockholderChain cast-vote u1 "against")

;; Abstain from voting on proposal ID 1
(contract-call? .StockholderChain cast-vote u1 "abstain")
```

### Proxy Voting

```clarity
;; Cast proxy vote on behalf of delegator
(contract-call? .StockholderChain cast-proxy-vote
  u1
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  "for")
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

- `initialize-company(name)`: Initialize the contract with company name (owner only)
- `register-shareholder(shareholder, shares)`: Register a new shareholder (owner only)
- `update-shares(shareholder, new-shares)`: Update shareholder's share count (owner only)

#### Delegation Functions

- `delegate-to-proxy(proxy)`: Delegate voting power to a proxy
- `revoke-proxy-delegation()`: Revoke existing proxy delegation

#### Proposal Management

- `create-proposal(title, description, voting-period)`: Create a new voting proposal
- `cast-vote(proposal-id, vote-type)`: Cast a direct vote on a proposal
- `cast-proxy-vote(proposal-id, delegator, vote-type)`: Cast a proxy vote

### Read-Only Functions

- `get-shareholder(address)`: Get shareholder information
- `get-proxy-delegation(address)`: Get proxy delegation details
- `get-proposal(proposal-id)`: Get proposal information
- `get-vote(proposal-id, voter)`: Get specific vote details
- `get-voting-power(address)`: Get current voting power of an address
- `get-proxy-voting-power(proxy-address)`: Get proxy's total voting power
- `get-proposal-counter()`: Get current proposal count
- `get-company-name()`: Get company name
- `is-proposal-active(proposal-id)`: Check if proposal is currently active

### Error Codes

- `ERR-UNAUTHORIZED (u100)`: Unauthorized access attempt
- `ERR-PROPOSAL-NOT-FOUND (u101)`: Proposal does not exist
- `ERR-PROPOSAL-EXPIRED (u102)`: Voting period has ended
- `ERR-ALREADY-VOTED (u103)`: Address has already voted
- `ERR-INVALID-SHARES (u104)`: Invalid share amount
- `ERR-PROPOSAL-ACTIVE (u105)`: Proposal is still active
- `ERR-INVALID-PROXY (u106)`: Invalid proxy address
- `ERR-SELF-PROXY (u107)`: Cannot delegate to self

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contracts
```

3. Initialize the company:
```clarity
(contract-call? .StockholderChain initialize-company "Your Company Name")
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet publish --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet publish --mainnet
```

## Testing

The project includes comprehensive test coverage using Vitest and Clarinet SDK.

### Run Tests

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

### Test Structure

Tests are located in the `tests/` directory and cover:
- Shareholder registration and management
- Proxy delegation functionality
- Proposal creation and voting
- Access control and security measures
- Edge cases and error conditions

## Security Notes

### Access Control

- Contract owner has exclusive rights to register shareholders and initialize the company
- Only registered shareholders can create proposals and vote
- Proxy voting requires valid delegation from the original shareholder

### Voting Integrity

- Each shareholder can vote only once per proposal
- Voting power is proportional to share ownership
- Proxy delegation does not allow self-delegation
- Votes cannot be cast after proposal expiration

### Best Practices

1. **Shareholder Verification**: Ensure proper KYC/AML compliance before registering shareholders
2. **Proposal Review**: Implement governance processes for proposal creation
3. **Proxy Monitoring**: Monitor proxy delegations for potential conflicts of interest
4. **Regular Audits**: Conduct regular security audits of the smart contract
5. **Backup Strategies**: Maintain off-chain records for disaster recovery

### Known Limitations

- The current implementation does not automatically calculate total proxy voting power across all delegations
- No built-in quorum checking mechanism
- Vote changes are not supported once cast
- Limited to ASCII strings for proposal titles and descriptions

## License

This project is licensed under the ISC License.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add comprehensive tests
5. Submit a pull request

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or contact the development team.