# RiskGauge

An oracle-fed protocol that tokenizes financial risk assessment accuracy, allowing users to derive synthetic risk exposure on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

RiskGauge is a decentralized protocol built on Stacks using Clarity smart contracts. It enables users to create risk assessments for financial assets, which are then validated by oracles. Users earn tokenized rewards based on their prediction accuracy, and can open synthetic positions to gain risk exposure.

The protocol introduces two fungible tokens:
- **Risk Token**: Earned by participating in assessments and used as collateral for synthetic positions
- **Accuracy Token**: Earned as rewards for accurate risk predictions, redeemable for risk tokens

## Features

### Risk Assessment System
- Create risk predictions for any asset identifier
- Oracle-validated resolution of assessments
- Accuracy scoring based on prediction vs. actual risk
- Historical tracking of assessor performance statistics

### Dual Token Economy
- **Risk Tokens**: Participation rewards and collateral mechanism
- **Accuracy Tokens**: Performance-based rewards with 10:1 redemption ratio

### Synthetic Positions
- Open leveraged risk exposure positions with 2:1 collateralization ratio
- Time-based yield accumulation
- Automatic collateral return with yield on position closure

### Oracle Infrastructure
- Whitelisted oracle system for trusted data feeds
- Real-time asset risk data submission
- Secure assessment resolution mechanism

### Protocol Governance
- Adjustable protocol fee rates (up to 10%)
- Oracle management by contract owner
- Transparent fee structure in basis points

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Max Risk Score | 1000 |
| Accuracy Threshold | 50% |
| Base Reward | 1,000,000 tokens |
| Default Protocol Fee | 0.25% (25 basis points) |
| Collateral Ratio | 50% minimum |
| Accuracy Token Redemption | 1:10 (accuracy:risk) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not the contract owner |
| u101 | ERR-NOT-ORACLE | Caller is not a registered oracle |
| u102 | ERR-INVALID-RISK-SCORE | Risk score exceeds maximum (1000) |
| u103 | ERR-ASSESSMENT-NOT-FOUND | Assessment ID does not exist |
| u104 | ERR-ALREADY-RESOLVED | Assessment has already been resolved |
| u105 | ERR-NOT-RESOLVED | Assessment has not been resolved yet |
| u106 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance or collateral |
| u107 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u108 | ERR-POSITION-NOT-FOUND | User has no open synthetic position |
| u109 | ERR-ZERO-AMOUNT | Amount cannot be zero |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Stacks CLI](https://docs.stacks.co/build-apps/cli) - For deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/RiskGauge.git
cd RiskGauge
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Windows
winget install clarinet

# Linux
wget -qO- https://raw.githubusercontent.com/hirosystems/clarinet/main/scripts/install.sh | sh
```

3. Navigate to the contract directory:
```bash
cd RiskGauge_contract
```

4. Check the contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating a Risk Assessment

Users can create risk assessments to predict the risk level of an asset:

```clarity
;; Create a risk assessment for asset "BTC-USD" with predicted risk of 450
(contract-call? .RiskGauge create-risk-assessment "BTC-USD" u450)
```

### Opening a Synthetic Position

Open a synthetic position with risk exposure and collateral:

```clarity
;; Open position with 1000 risk exposure and 500 collateral
;; Note: collateral must be >= 50% of risk-exposure
(contract-call? .RiskGauge open-synthetic-position u1000 u500)
```

### Closing a Synthetic Position

Close your position and receive collateral plus accumulated yield:

```clarity
(contract-call? .RiskGauge close-synthetic-position)
```

### Transferring Tokens

Transfer risk or accuracy tokens to another user:

```clarity
;; Transfer 100 risk tokens
(contract-call? .RiskGauge transfer-risk-tokens u100 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Transfer 50 accuracy tokens
(contract-call? .RiskGauge transfer-accuracy-tokens u50 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Redeeming Accuracy Tokens

Convert accuracy tokens to risk tokens at a 1:10 ratio:

```clarity
;; Redeem 100 accuracy tokens for 1000 risk tokens
(contract-call? .RiskGauge redeem-accuracy-tokens u100)
```

### Oracle Operations

Oracles can submit asset risk data and resolve assessments:

```clarity
;; Submit risk data for an asset (oracle only)
(contract-call? .RiskGauge submit-asset-risk "BTC-USD" u420)

;; Resolve an assessment with actual risk (oracle only)
(contract-call? .RiskGauge resolve-assessment u0 u420)
```

### Admin Operations

Contract owner can manage oracles and protocol settings:

```clarity
;; Add a new oracle
(contract-call? .RiskGauge add-oracle 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)

;; Remove an oracle
(contract-call? .RiskGauge remove-oracle 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)

;; Set protocol fee (in basis points, max 1000 = 10%)
(contract-call? .RiskGauge set-protocol-fee u50)
```

## Contract Functions

### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `add-oracle` | `oracle-address: principal` | Register a new oracle address |
| `remove-oracle` | `oracle-address: principal` | Remove an oracle from the registry |
| `set-protocol-fee` | `new-fee: uint` | Set protocol fee rate (max 1000 basis points) |

### Oracle Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `submit-asset-risk` | `asset-id: string-ascii, risk-score: uint` | Submit current risk score for an asset |
| `resolve-assessment` | `assessment-id: uint, actual-risk: uint` | Resolve a pending assessment with actual risk value |

### User Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-risk-assessment` | `asset-id: string-ascii, predicted-risk: uint` | Create a new risk prediction |
| `open-synthetic-position` | `risk-exposure: uint, collateral: uint` | Open a synthetic risk position |
| `close-synthetic-position` | - | Close existing position and claim returns |
| `transfer-risk-tokens` | `amount: uint, recipient: principal` | Transfer risk tokens to another user |
| `transfer-accuracy-tokens` | `amount: uint, recipient: principal` | Transfer accuracy tokens to another user |
| `redeem-accuracy-tokens` | `amount: uint` | Convert accuracy tokens to risk tokens |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-assessment` | `assessment-id: uint` | Assessment details or none |
| `get-assessor-stats` | `assessor: principal` | Assessor statistics or none |
| `get-asset-risk` | `asset-id: string-ascii` | Current asset risk data or none |
| `get-synthetic-position` | `user: principal` | User's synthetic position or none |
| `get-total-assessments` | - | Total number of assessments created |
| `get-risk-token-balance` | `account: principal` | Risk token balance |
| `get-accuracy-token-balance` | `account: principal` | Accuracy token balance |
| `is-oracle-registered` | `account: principal` | Whether account is a registered oracle |
| `get-protocol-fee` | - | Current protocol fee rate |
| `calculate-position-value` | `user: principal` | Current value of user's position |

## Deployment Guide

### Local Development

1. Start a local Clarinet console:
```bash
cd RiskGauge_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml` if needed.

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet before mainnet deployment.

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully.

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Register trusted oracles:
```clarity
(contract-call? .RiskGauge add-oracle 'ORACLE_ADDRESS)
```

2. Configure protocol fee if different from default:
```clarity
(contract-call? .RiskGauge set-protocol-fee u50)
```

## Security Notes

### Access Control
- Only the contract owner (deployer) can add/remove oracles and modify protocol fees
- Only registered oracles can submit asset risk data and resolve assessments
- Users can only close their own synthetic positions

### Risk Considerations

1. **Oracle Trust**: The protocol relies on trusted oracles for accurate risk data. Compromised oracles could affect assessment resolutions and user rewards.

2. **Collateralization**: Synthetic positions require minimum 50% collateral. Ensure sufficient risk tokens before opening positions.

3. **Token Economics**: Accuracy tokens are minted based on prediction performance. The 1:10 redemption ratio should be considered when planning token economics.

4. **Immutability**: Once deployed, the contract logic cannot be modified. Ensure thorough testing before mainnet deployment.

### Best Practices

- **For Users**:
  - Start with small assessments to understand the accuracy scoring system
  - Monitor your position value before closing synthetic positions
  - Keep track of your assessor statistics to optimize prediction strategies

- **For Oracles**:
  - Ensure data sources are reliable and up-to-date
  - Resolve assessments promptly to maintain protocol efficiency
  - Use consistent risk scoring methodology

- **For Contract Owner**:
  - Carefully vet oracle addresses before registration
  - Monitor protocol fee rates for market competitiveness
  - Maintain documentation of all oracle additions/removals

### Audit Recommendations

Before mainnet deployment, it is recommended to:
- Conduct a formal security audit
- Perform extensive testnet testing with edge cases
- Simulate oracle failure scenarios
- Test token transfer edge cases with zero amounts and maximum values

## License

This project is licensed under the MIT License - see the LICENSE file for details.

---

For questions or support, please open an issue in the repository.
