# TechIncubator

A secure multi-signature wallet smart contract built on the Stacks blockchain for startup incubation programs. TechIncubator implements a 2-of-2 multisig mechanism requiring approval from both the incubator and entrepreneur before executing fund transfers.

## Overview

TechIncubator provides a trustless solution for managing funds in startup incubation programs. By requiring dual authorization, the contract ensures that neither party can unilaterally withdraw funds, promoting transparency and accountability in the incubation relationship.

## Features

- **Multi-Signature Wallet Creation**: Create dedicated wallets for incubator-entrepreneur partnerships
- **Secure Fund Management**: Deposit and track STX balances for each wallet
- **Proposal-Based Withdrawals**: Implement a proposal system for fund transfers requiring dual approval
- **Time-Bound Proposals**: Automatic expiration of proposals after 24 hours (144 blocks)
- **Dual Authorization**: Both incubator and entrepreneur must sign proposals before execution
- **Balance Tracking**: Real-time balance monitoring for each wallet
- **Access Control**: Role-based permissions ensuring only authorized parties can interact with wallets

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Contract Type**: Multi-signature wallet
- **Proposal Expiration**: 144 blocks (~24 hours)
- **Signature Requirement**: 2-of-2 (incubator + entrepreneur)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v16 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TechIncubator
```

2. Navigate to the contract directory:
```bash
cd TechIncubator_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating a Wallet

Only the contract owner can create new wallets:

```clarity
(contract-call? .TechIncubator create-wallet 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)
;; Returns: (ok u0) - wallet-id
```

### Depositing Funds

Anyone can deposit STX into a wallet:

```clarity
(contract-call? .TechIncubator deposit u0 u1000000)
;; Deposits 1 STX (1000000 micro-STX) to wallet-id 0
;; Returns: (ok true)
```

### Proposing a Withdrawal

Either the incubator or entrepreneur can create a withdrawal proposal:

```clarity
(contract-call? .TechIncubator propose-withdrawal
    u0
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
    u500000
    u"Seed funding milestone 1")
;; Returns: (ok u0) - proposal-id
```

### Signing a Proposal

The second party must sign the proposal:

```clarity
(contract-call? .TechIncubator sign-proposal u0)
;; Returns: (ok true)
```

### Executing a Proposal

Once both parties have signed, anyone authorized can execute:

```clarity
(contract-call? .TechIncubator execute-proposal u0)
;; Returns: (ok true)
;; Transfers funds to recipient and marks proposal as executed
```

### Querying Wallet Information

```clarity
;; Get wallet details
(contract-call? .TechIncubator get-wallet u0)

;; Get wallet balance
(contract-call? .TechIncubator get-wallet-balance u0)

;; Get proposal details
(contract-call? .TechIncubator get-proposal u0)

;; Check authorization
(contract-call? .TechIncubator is-authorized u0 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get wallet count
(contract-call? .TechIncubator get-wallet-count)

;; Get proposal count
(contract-call? .TechIncubator get-proposal-count)
```

## Contract Functions Documentation

### Public Functions

#### `create-wallet`
Creates a new multi-signature wallet.

**Parameters:**
- `incubator` (principal): Address of the incubator
- `entrepreneur` (principal): Address of the entrepreneur

**Returns:** `(response uint uint)` - Wallet ID on success

**Authorization:** Contract owner only

**Errors:**
- `err-owner-only (u100)`: Caller is not the contract owner
- `err-wallet-exists (u111)`: Wallet already exists

---

#### `deposit`
Deposits STX into a specific wallet.

**Parameters:**
- `wallet-id` (uint): ID of the target wallet
- `amount` (uint): Amount in micro-STX to deposit

**Returns:** `(response bool uint)` - true on success

**Authorization:** Anyone

**Errors:**
- `err-wallet-not-found (u110)`: Wallet does not exist
- `err-invalid-amount (u102)`: Amount must be greater than 0

---

#### `propose-withdrawal`
Creates a withdrawal proposal for a wallet.

**Parameters:**
- `wallet-id` (uint): ID of the wallet
- `recipient` (principal): Address to receive funds
- `amount` (uint): Amount in micro-STX to withdraw
- `memo` (string-utf8 256): Description of the withdrawal

**Returns:** `(response uint uint)` - Proposal ID on success

**Authorization:** Incubator or entrepreneur of the wallet

**Errors:**
- `err-wallet-not-found (u110)`: Wallet does not exist
- `err-not-authorized (u101)`: Caller is not authorized
- `err-invalid-amount (u102)`: Amount must be greater than 0
- `err-insufficient-balance (u107)`: Wallet balance is insufficient

---

#### `sign-proposal`
Signs an existing proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to sign

**Returns:** `(response bool uint)` - true on success

**Authorization:** Incubator or entrepreneur (whichever hasn't signed yet)

**Errors:**
- `err-proposal-not-found (u103)`: Proposal does not exist
- `err-wallet-not-found (u110)`: Associated wallet not found
- `err-not-authorized (u101)`: Caller is not authorized
- `err-already-executed (u105)`: Proposal has been executed
- `err-proposal-expired (u106)`: Proposal has expired
- `err-already-signed (u104)`: Caller has already signed

---

#### `execute-proposal`
Executes a fully signed proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to execute

**Returns:** `(response bool uint)` - true on success

**Authorization:** Incubator or entrepreneur of the wallet

**Errors:**
- `err-proposal-not-found (u103)`: Proposal does not exist
- `err-wallet-not-found (u110)`: Associated wallet not found
- `err-not-authorized (u101)`: Both parties haven't signed or caller unauthorized
- `err-already-executed (u105)`: Proposal has been executed
- `err-proposal-expired (u106)`: Proposal has expired
- `err-insufficient-balance (u107)`: Wallet balance is insufficient

---

### Read-Only Functions

#### `get-wallet`
Retrieves wallet information.

**Parameters:**
- `wallet-id` (uint): ID of the wallet

**Returns:** `(optional {incubator: principal, entrepreneur: principal, created-at: uint})`

---

#### `get-wallet-balance`
Gets the current balance of a wallet.

**Parameters:**
- `wallet-id` (uint): ID of the wallet

**Returns:** `(response uint uint)` - Balance in micro-STX

---

#### `get-proposal`
Retrieves proposal details.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(optional {wallet-id: uint, recipient: principal, amount: uint, memo: string-utf8, incubator-signed: bool, entrepreneur-signed: bool, executed: bool, created-at: uint, expires-at: uint})`

---

#### `is-authorized`
Checks if a principal is authorized for a wallet.

**Parameters:**
- `wallet-id` (uint): ID of the wallet
- `caller` (principal): Address to check

**Returns:** `bool` - true if authorized

---

#### `get-wallet-count`
Returns the total number of wallets created.

**Returns:** `(response uint uint)` - Total wallet count

---

#### `get-proposal-count`
Returns the total number of proposals created.

**Returns:** `(response uint uint)` - Total proposal count

---

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review and test thoroughly on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

**Important:** Ensure you have sufficient STX for deployment fees and thoroughly test all functionality on testnet before deploying to mainnet.

### Devnet (Local) Testing

1. Start a local devnet:
```bash
clarinet integrate
```

2. Deploy and interact with the contract locally for development and testing

## Security Notes

### Best Practices

1. **Proposal Expiration**: Proposals automatically expire after 144 blocks (~24 hours). Expired proposals cannot be executed and must be recreated.

2. **Dual Authorization**: All withdrawals require signatures from both the incubator and entrepreneur. Neither party can unilaterally access funds.

3. **Balance Verification**: The contract verifies sufficient balance before allowing proposal creation and execution.

4. **Idempotency**: Proposals can only be executed once. The contract prevents double-execution through the `executed` flag.

5. **Access Control**: Only authorized parties (incubator and entrepreneur) can create proposals, sign, and execute transactions for their respective wallets.

### Known Limitations

1. **No Proposal Cancellation**: Once created, proposals cannot be cancelled. They must either be executed or allowed to expire.

2. **Single Owner**: Wallet creation is restricted to the contract owner (deployer). This is intentional for controlled wallet creation.

3. **No Partial Withdrawals**: Each proposal is atomic - the full proposed amount is transferred or nothing.

4. **Fixed Expiration**: Proposal expiration time is hardcoded to 144 blocks and cannot be customized per proposal.

### Audit Status

This contract has not undergone a formal security audit. Use at your own risk and consider engaging professional auditors before deploying to mainnet with significant funds.

### Recommendations

- Start with small amounts when first using the contract
- Test thoroughly on testnet before mainnet deployment
- Verify all proposal details before signing
- Monitor wallet balances regularly
- Keep track of proposal expiration times
- Ensure both parties have secure key management practices

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Caller is not authorized for this action |
| u102 | err-invalid-amount | Amount must be greater than zero |
| u103 | err-proposal-not-found | Proposal ID does not exist |
| u104 | err-already-signed | Caller has already signed this proposal |
| u105 | err-already-executed | Proposal has already been executed |
| u106 | err-proposal-expired | Proposal has passed expiration time |
| u107 | err-insufficient-balance | Wallet does not have sufficient funds |
| u108 | err-transfer-failed | STX transfer operation failed |
| u109 | err-invalid-signer | Signer is not valid for this wallet |
| u110 | err-wallet-not-found | Wallet ID does not exist |
| u111 | err-wallet-exists | Wallet already exists |

## Development

### Running Tests

```bash
npm test
# or
clarinet test
```

### Project Structure

```
TechIncubator/
├── README.md
└── TechIncubator_contract/
    ├── contracts/
    │   └── TechIncubator.clar
    ├── tests/
    │   └── TechIncubator.test.ts
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    └── vitest.config.js
```

## License

Please refer to the license file for licensing information.

## Support

For issues, questions, or contributions, please open an issue in the project repository.

## Changelog

### Version 1.0.0
- Initial release
- Multi-signature wallet creation
- Deposit functionality
- Proposal-based withdrawal system
- Dual authorization mechanism
- Time-bound proposal expiration
- Comprehensive read-only functions for state queries
