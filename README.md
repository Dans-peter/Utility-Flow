# Utility Flow Reputation System

A comprehensive smart contract for managing reputation scores in IoT-integrated smart metering systems on the Stacks blockchain.

## Overview

Utility Flow is a decentralized reputation management system designed for smart utility metering with IoT integration. The system tracks user behavior, rewards positive interactions, and penalizes negative actions to maintain a reliable and trustworthy utility network.

## Features

### Core Reputation System
- **Initial Score**: New users start with 500 reputation points (out of 1000 max)
- **Dynamic Scoring**: Reputation adjusts based on user interactions
- **Reputation Levels**: Text-based levels from "Critical" to "Excellent"
- **Premium Services**: Special access for high-reputation users (700+ score)

### IoT Integration
- **Smart Meter Registration**: Authorized IoT meters can be registered and managed
- **Interaction Tracking**: All reputation changes are linked to specific meter IDs
- **Threshold Management**: Different meters can have different reputation requirements
- **Audit Trail**: Complete history of all reputation changes

### Security Features
- **Owner-Only Functions**: Critical operations restricted to contract owner
- **Input Validation**: All inputs are validated before processing
- **Error Handling**: Comprehensive error codes for different failure scenarios

## Smart Contract Structure

### Constants

```clarity
ERR-NOT-AUTHORIZED (u100)      # Unauthorized access attempt
ERR-USER-NOT-FOUND (u101)      # User not registered
ERR-INVALID-SCORE (u102)       # Invalid reputation score
ERR-ALREADY-EXISTS (u103)      # User already registered
ERR-INSUFFICIENT-REPUTATION (u104)  # Reputation below threshold

MIN-REPUTATION (u0)            # Minimum possible reputation
MAX-REPUTATION (u1000)         # Maximum possible reputation
INITIAL-REPUTATION (u500)      # Starting reputation for new users
PENALTY-AMOUNT (u50)           # Points deducted for negative actions
REWARD-AMOUNT (u25)            # Points added for positive actions
```

### Data Structures

#### User Reputation Map
```clarity
user-reputation: {
  user: principal,
  score: uint,
  total-interactions: uint,
  positive-interactions: uint,
  negative-interactions: uint,
  last-updated: uint
}
```

#### Authorized Meters Map
```clarity
authorized-meters: {
  meter-id: string-ascii 64,
  owner: principal,
  is-active: bool,
  reputation-threshold: uint
}
```

#### Reputation History Map
```clarity
reputation-history: {
  user: principal,
  block-height: uint,
  old-score: uint,
  new-score: uint,
  interaction-type: string-ascii 32,
  meter-id: string-ascii 64
}
```

## Functions

### Public Functions

#### User Management

**`register-user()`**
- Registers a new user with initial reputation (500 points)
- Can only be called once per user
- Returns: `(ok true)` on success

**`check-reputation-threshold(user: principal, required-score: uint)`**
- Checks if a user meets a specific reputation threshold
- Returns: `(ok bool)` - true if user meets threshold

#### Meter Management (Owner Only)

**`register-meter(meter-id: string-ascii 64, threshold: uint)`**
- Registers a new IoT meter in the system
- Sets reputation threshold for meter access
- Returns: `(ok true)` on success

**`update-meter-status(meter-id: string-ascii 64, active: bool)`**
- Enables or disables a meter
- Returns: `(ok true)` on success

#### Reputation Updates

**`record-positive-interaction(user: principal, meter-id: string-ascii 64)`**
- Awards +25 reputation points for positive behavior
- Examples: accurate readings, timely payments, proper usage
- Returns: `(ok new-score)` on success

**`record-negative-interaction(user: principal, meter-id: string-ascii 64)`**
- Deducts -50 reputation points for negative behavior
- Examples: tampering, late payments, system abuse
- Returns: `(ok new-score)` on success

### Read-Only Functions

#### Basic Queries

**`get-user-reputation(user: principal)`**
- Returns complete reputation details for a user
- Returns: `(optional reputation-record)`

**`get-reputation-score(user: principal)`**
- Returns only the numerical reputation score
- Returns: `(optional uint)`

**`get-meter-info(meter-id: string-ascii 64)`**
- Returns meter registration details
- Returns: `(optional meter-record)`

**`get-reputation-history(user: principal, height: uint)`**
- Returns reputation change record at specific block height
- Returns: `(optional history-record)`

#### Advanced Queries

**`get-reputation-percentage(user: principal)`**
- Returns reputation as percentage (0-100%)
- Returns: `(optional uint)`

**`get-reputation-level(user: principal)`**
- Returns text description of reputation level
- Levels: "Critical" (0-199), "Poor" (200-399), "Fair" (400-599), "Good" (600-799), "Excellent" (800-1000)
- Returns: `(optional string-ascii)`

**`is-premium-eligible(user: principal)`**
- Checks if user qualifies for premium services (700+ score)
- Returns: `bool`

## Usage Examples

### Deploying and Initial Setup

```bash
# Deploy the contract
clarinet deploy

# Register as a user (as any principal)
(contract-call? .utility-flow register-user)

# Register a meter (as contract owner)
(contract-call? .utility-flow register-meter "METER-001" u600)
```

### Recording Interactions

```clarity
;; Record positive interaction (accurate meter reading)
(contract-call? .utility-flow record-positive-interaction 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE "METER-001")

;; Record negative interaction (late payment)
(contract-call? .utility-flow record-negative-interaction 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE "METER-001")
```

### Checking Reputation

```clarity
;; Get user's reputation score
(contract-call? .utility-flow get-reputation-score 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)

;; Check if user qualifies for premium services
(contract-call? .utility-flow is-premium-eligible 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)

;; Get reputation level description
(contract-call? .utility-flow get-reputation-level 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## Integration with IoT Systems

### Smart Meter Integration

1. **Meter Registration**: Register each IoT meter with a unique ID and reputation threshold
2. **Event Processing**: IoT systems call reputation functions based on meter events
3. **Access Control**: Check user reputation before allowing meter access or services

### Example IoT Integration Flow

```
1. IoT Meter detects usage → Smart Contract records positive interaction
2. Payment system detects late payment → Smart Contract records negative interaction  
3. User requests premium service → Smart Contract checks reputation threshold
4. Maintenance system validates user → Smart Contract returns reputation level
```

## Security Considerations

### Access Control
- Only contract owner can register/manage meters
- Users can only register themselves once
- All reputation updates require valid meter authorization

### Data Integrity
- Immutable audit trail of all reputation changes
- Timestamped records using Stacks block height
- Input validation prevents invalid scores

### Error Handling
- Comprehensive error codes for debugging
- Graceful handling of edge cases
- Protection against double-registration

## Development and Testing

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Node.js and npm for testing
- Stacks wallet for deployment

### Setup
```bash
# Clone the project
git clone <repository-url>
cd utility-flow

# Check contract syntax
clarinet check

# Run tests
npm install
npm test

# Console testing
clarinet console
```

### Testing Examples
```clarity
;; Test user registration
::set_tx_sender ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE
(contract-call? .utility-flow register-user)

;; Test reputation query
(contract-call? .utility-flow get-reputation-score ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## Deployment

### Testnet Deployment
```bash
# Configure network in Clarinet.toml
clarinet integrate

# Deploy to testnet
clarinet deployments apply --network testnet
```

### Mainnet Deployment
```bash
# Deploy to mainnet (ensure sufficient STX balance)
clarinet deployments apply --network mainnet
```

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## Support

For questions and support:
- Create an issue in the repository
- Contact the development team
- Check the [Stacks documentation](https://docs.stacks.co/) for Clarity language reference
