# GridFlow

Smart grid protocol providing synthetic exposure to grid modernization, energy storage infrastructure, and distributed renewable integration through tokenized grid assets and energy credit systems.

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

GridFlow is a decentralized protocol built on the Stacks blockchain using Clarity smart contracts. It enables users to gain synthetic exposure to renewable energy infrastructure through tokenized grid assets, energy credits, and staking mechanisms. The protocol tracks energy production, calculates carbon offsets, and rewards participants for contributing to grid modernization.

## Features

### Token System
- **GridFlow Token (GFT)**: The main protocol governance and utility token used for staking and rewards
- **Energy Credits**: Fungible tokens representing renewable energy contributions, minted when energy production is recorded
- **Grid Asset NFTs**: Non-fungible tokens representing ownership in grid infrastructure assets

### Grid Asset Types
The protocol supports five types of grid infrastructure assets:
- Solar installations
- Wind generation facilities
- Energy storage systems
- Grid nodes
- Transmission infrastructure

### Staking and Rewards
- Stake GFT tokens to earn block-based rewards
- Configurable reward rate per block
- 30-day staking lock period (~4,320 blocks)
- Accumulated reward tracking with pending rewards calculation

### Energy Pools
- Create and manage energy pools with configurable capacity
- Join pools by contributing energy credits
- Reward multipliers for pool participation
- Track participant contributions and claimed rewards

### Oracle Integration
- Price oracle for asset type valuations
- 24-hour price validity window (~144 blocks)
- Volatility index tracking
- Synthetic exposure value calculations

### Environmental Tracking
- Total energy generation metrics (kWh)
- Carbon offset calculations (approximately 0.4 kg CO2 per kWh)
- Per-user energy statistics

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Protocol Fee | 0.5% (50 basis points) |
| Max Token Supply | 1,000,000,000,000,000 (1 billion with 6 decimals) |
| Staking Lock Period | 4,320 blocks (~30 days) |
| Price Validity | 144 blocks (~24 hours) |
| Default Reward Rate | 100 tokens per block |

### Error Codes

| Code | Description |
|------|-------------|
| u1000 | Not authorized |
| u1001 | Insufficient balance |
| u1002 | Invalid amount |
| u1003 | Asset not found |
| u1004 | Asset already exists |
| u1005 | Invalid asset type |
| u1006 | Pool not found |
| u1007 | Pool inactive |
| u1008 | Staking locked |
| u1009 | Invalid oracle |
| u1010 | Price expired |
| u1011 | Zero value |
| u1012 | Overflow |

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/nodes-and-miners/run-a-node)
- Node.js (v18 or higher) for testing scripts

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/GridFlow.git
cd GridFlow
```

2. Install Clarinet dependencies:
```bash
cd GridFlow_contract
clarinet check
```

3. Run the test suite:
```bash
clarinet test
```

4. Start the local development console:
```bash
clarinet console
```

## Usage Examples

### Initializing the Protocol

```clarity
;; Contract owner initializes the protocol (one-time setup)
(contract-call? .GridFlow initialize)
```

### Minting Tokens

```clarity
;; Owner mints 1,000,000 GFT tokens to a recipient
(contract-call? .GridFlow mint-tokens u1000000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Registering a Grid Asset

```clarity
;; Register a new solar installation with 100 kW capacity
(contract-call? .GridFlow register-grid-asset
    u1                                  ;; ASSET-TYPE-SOLAR
    u100000                             ;; capacity in watts
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; location hash
    u5000000                            ;; synthetic value
)
```

### Recording Energy Production

```clarity
;; Record 500 kWh of energy produced by asset #1
(contract-call? .GridFlow record-energy-production u1 u500)
```

### Staking Tokens

```clarity
;; Stake 10,000 GFT tokens
(contract-call? .GridFlow stake u10000)

;; Check pending rewards
(contract-call? .GridFlow get-pending-rewards tx-sender)

;; Claim accumulated rewards
(contract-call? .GridFlow claim-rewards)

;; Unstake tokens (after lock period)
(contract-call? .GridFlow unstake u10000)
```

### Energy Pool Participation

```clarity
;; Owner creates an energy pool
(contract-call? .GridFlow create-energy-pool
    u1      ;; pool-id
    u1      ;; pool-type
    u100000 ;; total capacity
    u150    ;; reward multiplier (1.5x)
)

;; User joins the pool with 1000 energy credits
(contract-call? .GridFlow join-energy-pool u1 u1000)
```

### Querying Protocol State

```clarity
;; Get protocol statistics
(contract-call? .GridFlow get-protocol-stats)

;; Get token supply information
(contract-call? .GridFlow get-token-supply)

;; Get user's staking position
(contract-call? .GridFlow get-staking-position 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get grid asset details
(contract-call? .GridFlow get-grid-asset u1)

;; Get user energy statistics
(contract-call? .GridFlow get-user-energy-stats 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions

### Public Functions

| Function | Description | Access |
|----------|-------------|--------|
| `initialize` | One-time protocol initialization | Owner only |
| `mint-tokens` | Mint GFT tokens to recipient | Owner only |
| `transfer-tokens` | Transfer GFT tokens between accounts | Token holder |
| `register-grid-asset` | Register new grid infrastructure asset | Public |
| `record-energy-production` | Record energy output for an asset | Asset owner |
| `stake` | Stake GFT tokens for rewards | Public |
| `unstake` | Withdraw staked tokens (after lock period) | Staker |
| `claim-rewards` | Claim accumulated staking rewards | Staker |
| `create-energy-pool` | Create new energy pool | Owner only |
| `join-energy-pool` | Join pool by contributing energy credits | Public |
| `update-price` | Update asset type price data | Oracle only |
| `transfer-grid-asset` | Transfer grid asset NFT ownership | Asset owner |

### Admin Functions

| Function | Description |
|----------|-------------|
| `set-protocol-paused` | Pause or unpause protocol operations |
| `set-treasury` | Update treasury address |
| `set-oracle` | Update oracle address |
| `set-reward-rate` | Update staking reward rate per block |
| `deactivate-asset` | Deactivate a grid asset |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-balance` | Get GFT token balance for account |
| `get-energy-balance` | Get energy credit balance for account |
| `get-grid-asset` | Get grid asset details by ID |
| `get-asset-owner` | Get NFT owner for asset ID |
| `get-staking-position` | Get staking position for user |
| `get-energy-pool` | Get energy pool details by ID |
| `get-pool-participation` | Get user's pool participation details |
| `get-asset-price` | Get price data for asset type |
| `get-user-energy-stats` | Get energy statistics for user |
| `get-protocol-stats` | Get overall protocol statistics |
| `get-token-supply` | Get token supply information |
| `is-price-valid` | Check if asset price is within validity window |
| `calculate-synthetic-exposure` | Calculate synthetic value for asset |
| `get-pending-rewards` | Preview pending staking rewards |

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet and ensure you have testnet STX:
```bash
stx make_keychain -t > keychain.json
```

2. Deploy the contract to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Initialize the protocol after deployment:
```bash
stx call_contract_func <contract-address> GridFlow initialize --testnet
```

### Mainnet Deployment

1. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

2. Review the deployment plan in `deployments/default.mainnet-plan.yaml`

3. Apply deployment (requires mainnet STX for gas):
```bash
clarinet deployments apply --mainnet
```

4. Verify deployment on the Stacks Explorer:
   - Navigate to https://explorer.stacks.co
   - Search for your contract address

### Post-Deployment Configuration

1. Initialize the protocol:
```clarity
(contract-call? .GridFlow initialize)
```

2. Set up the oracle address:
```clarity
(contract-call? .GridFlow set-oracle 'SP_ORACLE_ADDRESS)
```

3. Configure initial asset prices via oracle:
```clarity
(contract-call? .GridFlow update-price u1 u1000000 u50)  ;; Solar
(contract-call? .GridFlow update-price u2 u1200000 u60)  ;; Wind
(contract-call? .GridFlow update-price u3 u800000 u40)   ;; Storage
(contract-call? .GridFlow update-price u4 u500000 u30)   ;; Grid Node
(contract-call? .GridFlow update-price u5 u2000000 u70)  ;; Transmission
```

4. Mint initial token supply:
```clarity
(contract-call? .GridFlow mint-tokens u100000000000 'SP_TREASURY_ADDRESS)
```

## Security Notes

### Access Control
- The contract uses a single owner pattern with `CONTRACT-OWNER` set at deployment
- Oracle functions are restricted to the designated oracle address
- Asset operations are restricted to asset owners
- Admin functions are protected by owner-only checks

### Known Considerations
- The staking lock period is enforced in blocks (~30 days at 10-minute block times)
- Price oracle data expires after 144 blocks (~24 hours) and should be refreshed regularly
- The protocol can be paused by the owner to halt operations in case of emergencies
- Energy credit minting is tied to energy production recording, which requires asset ownership

### Recommendations
- Deploy with a multi-signature wallet as the contract owner for production use
- Implement off-chain monitoring for oracle price freshness
- Conduct thorough testing on testnet before mainnet deployment
- Consider implementing time-locked admin operations for critical functions
- Regular audits are recommended before handling significant value

### Audit Status
This contract has not been audited. Use at your own risk in production environments.

## License

This project is licensed under the MIT License. See the LICENSE file for details.
