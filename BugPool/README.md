# BugPool Smart Contract

A decentralized bug bounty pool system built on the Stacks blockchain using Clarity smart contracts. BugPool enables communities to crowdfund bug bounties and reward security researchers for finding and reporting vulnerabilities.

## 🎯 Overview

BugPool is a transparent, decentralized bug bounty management system that allows:

- **Contributors** to pool STX tokens for bug bounties
- **Researchers** to submit bug reports and claim rewards
- **Contract Owners** to approve legitimate bug reports and manage the pool

All transactions and bug reports are permanently recorded on the Stacks blockchain, ensuring transparency and immutability.

## ✨ Features

### Core Functionality

- **Decentralized Fund Pool**: Community-driven bug bounty funding
- **Transparent Reporting**: All bug reports stored on-chain
- **Approval Workflow**: Owner-moderated bug verification process
- **Automatic Payouts**: Approved researchers claim rewards directly
- **Contributor Tracking**: Monitor individual contributions
- **Withdrawal System**: Contributors can withdraw unclaimed funds
- **Status Management**: Track bug lifecycle (pending → approved/rejected → resolved)

### Security Features

- Owner-only administrative functions
- Authorization checks for all sensitive operations
- Balance validation before transfers
- Double-claim prevention
- Status-based access control

## 🏗️ Architecture

### Data Structures

#### Data Variables
```clarity
pool-balance          ; Total STX in the pool
total-contributors    ; Number of unique contributors
total-bugs-reported   ; Total bugs submitted
total-bugs-resolved   ; Total bugs paid out
bug-id-nonce         ; Counter for bug IDs
```

#### Data Maps

**contributors**
- Key: `principal`
- Value: `uint` (contribution amount)

**bug-reports**
- Key: `uint` (bug ID)
- Value: `{reporter, title, severity, reward-amount, status, submitted-at, resolved-at}`

**bug-approvals**
- Key: `uint` (bug ID)
- Value: `{approved, approved-by, approved-at}`

## 📝 Contract Specification

### Constants

```clarity
contract-owner           ; Deployer address
err-owner-only          ; u100
err-not-found           ; u101
err-already-exists      ; u102
err-insufficient-balance ; u103
err-invalid-amount      ; u104
err-already-claimed     ; u105
err-not-approved        ; u106
err-unauthorized        ; u107
```

### Bug Status States

- `pending` - Initial state after submission
- `approved` - Verified by contract owner
- `rejected` - Dismissed by contract owner
- `resolved` - Reward claimed by reporter

## 🚀 Installation & Deployment

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- Node.js v16+ (for testing frameworks)
- Stacks wallet (for mainnet deployment)

### Local Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd bugpool-contract
   ```

2. **Initialize Clarinet project** (if not already initialized)
   ```bash
   clarinet new bugpool
   cd bugpool
   ```

3. **Add the contract**
   ```bash
   # Copy BugPool.clar to contracts/ directory
   cp /path/to/BugPool.clar contracts/
   ```

4. **Update Clarinet.toml**
   ```toml
   [contracts.bugpool]
   path = "contracts/BugPool.clar"
   ```

### Testing Locally

```bash
# Check syntax
clarinet check

# Run in console
clarinet console

# Run tests
clarinet test
```

### Deployment

#### Testnet Deployment
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

#### Mainnet Deployment
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## 📖 Usage Guide

### For Contributors

#### 1. Contribute to the Pool

```clarity
(contract-call? .bugpool contribute u1000000) ;; Contribute 1 STX (1,000,000 microSTX)
```

#### 2. Check Your Contribution

```clarity
(contract-call? .bugpool get-contributor-amount tx-sender)
```

#### 3. Withdraw Contribution (if needed)

```clarity
(contract-call? .bugpool withdraw-contribution u500000) ;; Withdraw 0.5 STX
```

### For Security Researchers

#### 1. Submit a Bug Report

```clarity
(contract-call? .bugpool submit-bug-report 
  "SQL Injection in login form"  ;; Title
  "critical"                      ;; Severity
  u5000000)                       ;; Reward: 5 STX
```

#### 2. Check Bug Status

```clarity
(contract-call? .bugpool get-bug-report u1) ;; Check bug ID 1
```

#### 3. Claim Reward (after approval)

```clarity
(contract-call? .bugpool claim-reward u1) ;; Claim reward for bug ID 1
```

### For Contract Owner

#### 1. Review Bug Reports

```clarity
(contract-call? .bugpool get-bug-report u1)
(contract-call? .bugpool get-bug-approval u1)
```

#### 2. Approve Valid Bugs

```clarity
(contract-call? .bugpool approve-bug-report u1)
```

#### 3. Reject Invalid Bugs

```clarity
(contract-call? .bugpool reject-bug-report u2)
```

## 🔧 Function Reference

### Public Functions

#### `contribute (amount uint) → (response uint)`
Contribute STX to the bug bounty pool.

**Parameters:**
- `amount`: Amount in microSTX (1 STX = 1,000,000 microSTX)

**Returns:** Amount contributed

**Errors:**
- `err-invalid-amount` (u104): Amount must be greater than 0

**Example:**
```clarity
(contract-call? .bugpool contribute u10000000) ;; 10 STX
```

---

#### `submit-bug-report (title, severity, reward-amount) → (response uint)`
Submit a new bug report to the pool.

**Parameters:**
- `title`: Bug description (max 100 ASCII characters)
- `severity`: Bug severity level (e.g., "critical", "high", "medium", "low")
- `reward-amount`: Requested reward in microSTX

**Returns:** New bug ID

**Errors:**
- `err-invalid-amount` (u104): Reward must be greater than 0
- `err-insufficient-balance` (u103): Pool doesn't have enough funds

**Example:**
```clarity
(contract-call? .bugpool submit-bug-report 
  "XSS vulnerability" 
  "high" 
  u3000000)
```

---

#### `approve-bug-report (bug-id uint) → (response bool)`
Approve a submitted bug report (owner only).

**Parameters:**
- `bug-id`: ID of the bug to approve

**Returns:** `true` on success

**Errors:**
- `err-owner-only` (u100): Caller is not contract owner
- `err-not-found` (u101): Bug ID doesn't exist
- `err-already-claimed` (u105): Bug already processed

**Example:**
```clarity
(contract-call? .bugpool approve-bug-report u1)
```

---

#### `reject-bug-report (bug-id uint) → (response bool)`
Reject a submitted bug report (owner only).

**Parameters:**
- `bug-id`: ID of the bug to reject

**Returns:** `true` on success

**Errors:**
- `err-owner-only` (u100): Caller is not contract owner
- `err-not-found` (u101): Bug ID doesn't exist
- `err-already-claimed` (u105): Bug already processed

---

#### `claim-reward (bug-id uint) → (response uint)`
Claim reward for an approved bug report.

**Parameters:**
- `bug-id`: ID of the approved bug

**Returns:** Reward amount received

**Errors:**
- `err-not-found` (u101): Bug ID doesn't exist
- `err-unauthorized` (u107): Caller is not the bug reporter
- `err-not-approved` (u106): Bug not approved yet
- `err-insufficient-balance` (u103): Pool lacks funds

**Example:**
```clarity
(contract-call? .bugpool claim-reward u1)
```

---

#### `withdraw-contribution (amount uint) → (response uint)`
Withdraw contributed funds from the pool.

**Parameters:**
- `amount`: Amount to withdraw in microSTX

**Returns:** Amount withdrawn

**Errors:**
- `err-invalid-amount` (u104): Amount must be greater than 0
- `err-insufficient-balance` (u103): Insufficient contributor or pool balance

---

### Read-Only Functions

#### `get-pool-balance () → (response uint)`
Get total STX in the pool.

#### `get-contributor-amount (contributor principal) → (response uint)`
Get contribution amount for a specific address.

#### `get-total-contributors () → (response uint)`
Get number of unique contributors.

#### `get-total-bugs-reported () → (response uint)`
Get total number of bugs submitted.

#### `get-total-bugs-resolved () → (response uint)`
Get number of bugs that have been paid out.

#### `get-bug-report (bug-id uint) → (response (optional {...}))`
Get details of a specific bug report.

#### `get-bug-approval (bug-id uint) → (response (optional {...}))`
Get approval status of a bug.

#### `is-contract-owner (address principal) → (response bool)`
Check if an address is the contract owner.

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-found` | Bug report or data not found |
| u102 | `err-already-exists` | Resource already exists |
| u103 | `err-insufficient-balance` | Insufficient STX balance |
| u104 | `err-invalid-amount` | Invalid amount (must be > 0) |
| u105 | `err-already-claimed` | Bug already processed |
| u106 | `err-not-approved` | Bug not approved for payout |
| u107 | `err-unauthorized` | Caller not authorized |

## 🔒 Security Considerations

### Access Control
- Only the contract owner can approve/reject bugs
- Only the original reporter can claim rewards for their bugs
- All state changes are validated before execution

### Financial Security
- Balance checks before all transfers
- Protection against double-claiming
- Contributor funds tracked separately
- Pool balance always matches sum of contributions minus payouts

### Best Practices
1. **For Owners**: Verify bugs thoroughly before approval
2. **For Contributors**: Only contribute what you can afford
3. **For Reporters**: Provide detailed, actionable bug reports
4. **General**: Always check transaction results and error codes

### Known Limitations
- No automatic bug verification (requires manual owner approval)
- Once approved, bugs cannot be un-approved
- Withdrawals don't distinguish between active/pending bug rewards
- No multi-signature owner functionality

## 🧪 Testing

### Unit Tests Example

Create `tests/bugpool_test.ts`:

```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Can contribute to pool",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const wallet1 = accounts.get('wallet_1')!;
        
        let block = chain.mineBlock([
            Tx.contractCall('bugpool', 'contribute', 
                [types.uint(1000000)], 
                wallet1.address)
        ]);
        
        block.receipts[0].result.expectOk().expectUint(1000000);
    },
});

Clarinet.test({
    name: "Can submit and approve bug report",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const wallet1 = accounts.get('wallet_1')!;
        
        let block = chain.mineBlock([
            // Contribute first
            Tx.contractCall('bugpool', 'contribute', 
                [types.uint(5000000)], 
                wallet1.address),
            // Submit bug
            Tx.contractCall('bugpool', 'submit-bug-report',
                [
                    types.ascii("Test bug"),
                    types.ascii("high"),
                    types.uint(1000000)
                ],
                wallet1.address),
            // Approve bug
            Tx.contractCall('bugpool', 'approve-bug-report',
                [types.uint(1)],
                deployer.address)
        ]);
        
        assertEquals(block.receipts.length, 3);
        block.receipts[2].result.expectOk().expectBool(true);
    },
});
```

Run tests:
```bash
clarinet test
```

## 🤝 Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for new functionality
4. Ensure all tests pass (`clarinet test`)
5. Commit your changes (`git commit -m 'Add amazing feature'`)
6. Push to the branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

### Development Guidelines

- Follow Clarity best practices
- Add comprehensive tests for new features
- Update documentation for API changes
- Use descriptive commit messages
- Ensure code passes `clarinet check`