# ReturnsProtocol

A decentralized capital distribution framework for the Stacks blockchain that enables token holders to govern capital allocations through a proposal and voting mechanism.

## Overview

ReturnsProtocol is a smart contract written in Clarity that provides a transparent, democratic system for managing and distributing capital. Token holders can deposit STX into the protocol, create proposals for capital distribution, vote on proposals using their governance tokens, and execute approved distributions.

## Features

- **Governance Token System**: Fungible governance tokens that grant voting rights to holders
- **Capital Management**: Secure deposit and withdrawal of STX capital into protocol reserves
- **Proposal Creation**: Token holders can create proposals for capital distribution with descriptions
- **Democratic Voting**: Weighted voting system based on governance token holdings
- **Quorum Requirements**: Proposals must meet 20% quorum and 51% approval thresholds to pass
- **Time-Locked Voting**: Fixed voting period of 1440 blocks (approximately 10 days)
- **Proposal Execution**: Automatic fund distribution upon successful proposal passage
- **Emergency Controls**: Protocol pause functionality for security purposes
- **Transparency**: All proposals, votes, and distributions are recorded on-chain

## Technical Specifications

### Blockchain
- **Platform**: Stacks
- **Language**: Clarity 3
- **Token Standard**: SIP-010 compatible fungible token

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Voting Period | 1440 blocks | ~10 days for proposal voting |
| Quorum Threshold | 20% | Minimum participation required |
| Approval Threshold | 51% | Minimum yes votes to pass |

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Caller lacks required permissions |
| u102 | err-insufficient-balance | Insufficient funds for operation |
| u103 | err-invalid-amount | Amount must be greater than zero |
| u104 | err-proposal-not-found | Proposal ID does not exist |
| u105 | err-proposal-expired | Proposal voting period has ended |
| u106 | err-proposal-not-passed | Proposal did not meet voting requirements |
| u107 | err-already-voted | Voter has already cast vote |
| u108 | err-proposal-already-executed | Proposal has been executed |
| u109 | err-invalid-proposal | Proposal parameters are invalid |
| u110 | err-distribution-failed | Capital distribution transaction failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/ReturnsProtocol.git
cd ReturnsProtocol
```

2. Navigate to the contract directory:
```bash
cd ReturnsProtocol_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize Governance Tokens

The contract owner must initialize governance tokens for founding members:

```clarity
(contract-call? .ReturnsProtocol initialize-governance
  (list
    { recipient: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM, amount: u1000000 }
    { recipient: 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG, amount: u500000 }
  )
)
```

### Deposit Capital

Any user can deposit STX into the protocol:

```clarity
(contract-call? .ReturnsProtocol deposit-capital u1000000)
```

### Create a Proposal

Token holders can create distribution proposals:

```clarity
(contract-call? .ReturnsProtocol create-proposal
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
  u100000
  u"Funding for community development project"
)
```

### Vote on a Proposal

Token holders vote with their governance tokens:

```clarity
;; Vote yes on proposal #1
(contract-call? .ReturnsProtocol vote u1 true)

;; Vote no on proposal #1
(contract-call? .ReturnsProtocol vote u1 false)
```

### Execute a Proposal

After voting period ends and proposal passes, anyone can execute:

```clarity
(contract-call? .ReturnsProtocol execute-proposal u1)
```

### Transfer Governance Tokens

Token holders can transfer their voting rights:

```clarity
(contract-call? .ReturnsProtocol transfer-tokens
  u1000
  tx-sender
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
)
```

### Withdraw Capital

Depositors can withdraw their capital:

```clarity
(contract-call? .ReturnsProtocol withdraw-capital u500000)
```

## Contract Functions Documentation

### Public Functions

#### initialize-governance
```clarity
(initialize-governance (recipients (list 10 { recipient: principal, amount: uint })))
```
Initializes governance tokens for up to 10 founding members. Owner only.

**Parameters:**
- `recipients`: List of recipient principals and token amounts

**Returns:** `(response uint uint)`

---

#### deposit-capital
```clarity
(deposit-capital (amount uint))
```
Deposits STX into the protocol reserves.

**Parameters:**
- `amount`: Amount of STX to deposit (in micro-STX)

**Returns:** `(response uint uint)`

---

#### withdraw-capital
```clarity
(withdraw-capital (amount uint))
```
Withdraws deposited STX from protocol reserves.

**Parameters:**
- `amount`: Amount of STX to withdraw (in micro-STX)

**Returns:** `(response uint uint)`

---

#### create-proposal
```clarity
(create-proposal (recipient principal) (amount uint) (description (string-utf8 256)))
```
Creates a new capital distribution proposal.

**Parameters:**
- `recipient`: Principal to receive funds if proposal passes
- `amount`: Amount of STX to distribute (in micro-STX)
- `description`: UTF-8 string description (max 256 characters)

**Returns:** `(response uint uint)` - Proposal ID

---

#### vote
```clarity
(vote (proposal-id uint) (vote-yes bool))
```
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-yes`: true for yes, false for no

**Returns:** `(response bool uint)`

---

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint))
```
Executes a passed proposal and distributes capital.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(response bool uint)`

---

#### transfer-tokens
```clarity
(transfer-tokens (amount uint) (sender principal) (recipient principal))
```
Transfers governance tokens between accounts.

**Parameters:**
- `amount`: Number of tokens to transfer
- `sender`: Token sender (must be tx-sender)
- `recipient`: Token recipient

**Returns:** `(response bool uint)`

---

#### mint-tokens
```clarity
(mint-tokens (amount uint) (recipient principal))
```
Mints new governance tokens. Owner only.

**Parameters:**
- `amount`: Number of tokens to mint
- `recipient`: Recipient of minted tokens

**Returns:** `(response bool uint)`

---

#### set-protocol-active
```clarity
(set-protocol-active (active bool))
```
Pauses or unpauses the protocol. Owner only.

**Parameters:**
- `active`: true to activate, false to pause

**Returns:** `(response bool uint)`

---

### Read-Only Functions

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Retrieves proposal details.

**Returns:** Optional proposal data structure

---

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Retrieves vote details for a specific voter and proposal.

**Returns:** Optional vote data structure

---

#### get-capital-balance
```clarity
(get-capital-balance (account principal))
```
Returns the capital balance deposited by an account.

**Returns:** `uint`

---

#### get-total-capital
```clarity
(get-total-capital)
```
Returns total capital held in protocol reserves.

**Returns:** `(response uint uint)`

---

#### get-proposal-nonce
```clarity
(get-proposal-nonce)
```
Returns the current proposal counter.

**Returns:** `(response uint uint)`

---

#### get-token-balance
```clarity
(get-token-balance (account principal))
```
Returns governance token balance for an account.

**Returns:** `(response uint uint)`

---

#### get-token-supply
```clarity
(get-token-supply)
```
Returns total governance token supply.

**Returns:** `(response uint uint)`

---

#### check-proposal-status
```clarity
(check-proposal-status (proposal-id uint))
```
Checks if a proposal meets requirements to pass.

**Returns:** `(response { quorum-met: bool, approved: bool, expired: bool, executed: bool } uint)`

---

#### get-protocol-status
```clarity
(get-protocol-status)
```
Returns whether the protocol is active or paused.

**Returns:** `(response bool uint)`

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet settings:
```bash
cd ReturnsProtocol_contract
```

2. Update `settings/Testnet.toml` with your deployment address

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Audit the contract thoroughly before mainnet deployment

2. Update `settings/Mainnet.toml` with production parameters

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify deployment on Stacks explorer

5. Initialize governance tokens:
```bash
# Use Stacks wallet or CLI to call initialize-governance
```

## Security Notes

### Critical Considerations

1. **Owner Privileges**: The contract owner has elevated permissions including:
   - Initializing governance tokens
   - Minting new governance tokens
   - Pausing/unpausing the protocol
   - Consider using a multi-sig wallet or DAO for owner address

2. **Voting Power Concentration**: Governance token distribution determines voting power. Ensure fair initial distribution to prevent governance attacks.

3. **Capital Lock**: Capital deposited can only be withdrawn by the original depositor. Ensure users understand this limitation.

4. **Proposal Finality**: Once executed, proposals cannot be reversed. Voters should carefully review proposals.

5. **Time-Based Attacks**: The voting period is block-based (~10 days). Consider network congestion during critical votes.

6. **Re-entrancy**: The contract uses Clarity's native protections against re-entrancy attacks.

7. **Integer Overflow**: Clarity's type system prevents integer overflow/underflow vulnerabilities.

### Best Practices

- Always verify proposal details before voting
- Monitor governance token distribution to prevent centralization
- Use the emergency pause function only when necessary
- Regularly audit the protocol's capital reserves
- Test thoroughly on testnet before mainnet deployment
- Consider implementing timelocks for critical parameter changes
- Document all governance decisions on-chain or via IPFS

### Auditing

This contract should undergo professional security audits before handling significant capital. Key areas for audit focus:

- Voting mechanism integrity
- Capital distribution logic
- Access control implementations
- Token minting and transfer functions
- Emergency pause functionality

## License

This project is licensed under the MIT License.

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Support

For questions and support:
- Open an issue on GitHub
- Join our community Discord
- Check the Clarity documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarity for the Stacks blockchain ecosystem.
