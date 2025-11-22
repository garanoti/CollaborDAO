# CollaborDAO

A decentralized autonomous organization (DAO) smart contract for creative collaboration, enabling community-driven artist booking decisions and performance partnership approvals through reputation-based governance.

## Overview

CollaborDAO is a Clarity smart contract built on the Stacks blockchain that empowers creative communities to make collective decisions about artist bookings and collaborative partnerships. The platform uses a reputation-based voting system where community members earn influence through successful proposals and participation.

## Features

- **Artist Profile Management**: Register and maintain artist profiles with genre classification
- **Reputation-Based Governance**: Members earn reputation through successful proposals and community participation
- **Booking Proposal System**: Create and vote on artist booking proposals with venue, date, and budget details
- **Partnership Proposals**: Propose and approve collaborative partnerships between artists
- **Weighted Voting**: Voting power is determined by member reputation scores
- **Time-Bound Voting**: All proposals have a fixed voting period of approximately 10 days (1440 blocks)
- **Automatic Execution**: Proposals are executed based on majority vote after the voting period ends
- **Reputation Rewards**: Successful proposers earn reputation points for approved proposals

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Voting Duration**: 1440 blocks (~10 days at 10 minutes per block)
- **Minimum Reputation to Propose**: 100 points
- **Default Voter Reputation**: 10 points
- **New Artist Base Reputation**: 50 points

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CollaborDAO
```

2. Install dependencies:
```bash
cd CollaborDAO_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Register as an Artist

```clarity
(contract-call? .CollaborDAO register-artist "Artist Name" "Electronic")
```

### Update Artist Profile

```clarity
(contract-call? .CollaborDAO update-artist-profile "New Name" "Jazz")
```

### Create a Booking Proposal

```clarity
(contract-call? .CollaborDAO create-booking-proposal
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; artist principal
    "Blue Note Jazz Club"                        ;; venue
    u1735776000                                   ;; event date (unix timestamp)
    u5000                                         ;; budget in microSTX
    u"Summer concert series featuring new album") ;; description
```

### Vote on a Booking Proposal

```clarity
(contract-call? .CollaborDAO vote-on-booking
    u0      ;; proposal-id
    true)   ;; vote-for (true for yes, false for no)
```

### Execute a Booking Proposal

```clarity
(contract-call? .CollaborDAO execute-booking-proposal u0)
```

### Create a Partnership Proposal

```clarity
(contract-call? .CollaborDAO create-partnership-proposal
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; partner-a
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE  ;; partner-b
    "Joint Album Production"                      ;; collaboration-type
    u"Collaborative project for new EP release")  ;; description
```

### Vote on a Partnership Proposal

```clarity
(contract-call? .CollaborDAO vote-on-partnership
    u0      ;; proposal-id
    true)   ;; vote-for
```

### Execute a Partnership Proposal

```clarity
(contract-call? .CollaborDAO execute-partnership-proposal u0)
```

### Deactivate a Partnership

```clarity
(contract-call? .CollaborDAO deactivate-partnership
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; partner-a
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE) ;; partner-b
```

### Query Functions

```clarity
;; Get artist profile
(contract-call? .CollaborDAO get-artist 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get member reputation
(contract-call? .CollaborDAO get-reputation 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get booking proposal details
(contract-call? .CollaborDAO get-booking-proposal u0)

;; Get partnership proposal details
(contract-call? .CollaborDAO get-partnership-proposal u0)

;; Get partnership status
(contract-call? .CollaborDAO get-partnership
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)

;; Check if user voted on booking proposal
(contract-call? .CollaborDAO has-voted-on-booking u0 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Check if user voted on partnership proposal
(contract-call? .CollaborDAO has-voted-on-partnership u0 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get current proposal nonce
(contract-call? .CollaborDAO get-proposal-nonce)

;; Get contract owner
(contract-call? .CollaborDAO get-contract-owner)
```

## Contract Functions Documentation

### Public Functions

#### Artist Management

**`register-artist`**
- **Parameters**: `name` (string-ascii 50), `genre` (string-ascii 30)
- **Returns**: `(response bool uint)`
- **Description**: Register a new artist profile with name and genre. Artists start with 50 reputation points.
- **Errors**: `err-already-exists (u102)` if artist already registered

**`update-artist-profile`**
- **Parameters**: `name` (string-ascii 50), `genre` (string-ascii 30)
- **Returns**: `(response bool uint)`
- **Description**: Update an existing artist profile's name and genre
- **Errors**: `err-not-found (u101)` if artist not registered

#### Reputation Management

**`award-reputation`**
- **Parameters**: `member` (principal), `amount` (uint)
- **Returns**: `(response bool uint)`
- **Description**: Award reputation points to a member (owner only)
- **Errors**: `err-owner-only (u100)` if caller is not contract owner

#### Booking Proposals

**`create-booking-proposal`**
- **Parameters**:
  - `artist` (principal) - Artist to be booked
  - `venue` (string-ascii 100) - Venue name
  - `event-date` (uint) - Event date timestamp
  - `budget` (uint) - Proposed budget
  - `description` (string-utf8 500) - Proposal description
- **Returns**: `(response uint uint)` - Returns proposal ID on success
- **Description**: Create a new booking proposal for community voting
- **Requirements**: Proposer must have at least 100 reputation points
- **Errors**:
  - `err-insufficient-reputation (u107)` if proposer lacks reputation
  - `err-not-found (u101)` if artist not registered

**`vote-on-booking`**
- **Parameters**: `proposal-id` (uint), `vote-for` (bool)
- **Returns**: `(response bool uint)`
- **Description**: Cast a weighted vote on a booking proposal
- **Requirements**: Voting period must be active
- **Errors**:
  - `err-already-voted (u106)` if user already voted
  - `err-voting-closed (u104)` if voting period ended
  - `err-not-found (u101)` if proposal doesn't exist

**`execute-booking-proposal`**
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(response bool uint)` - Returns approval status
- **Description**: Execute a booking proposal after voting period ends
- **Effects**:
  - Approves artist if votes-for > votes-against
  - Awards 10 reputation to artist
  - Awards 20 reputation to proposer if approved
- **Requirements**: Voting period must have ended
- **Errors**:
  - `err-voting-active (u105)` if voting still ongoing
  - `err-invalid-proposal (u108)` if already executed
  - `err-not-found (u101)` if proposal doesn't exist

#### Partnership Proposals

**`create-partnership-proposal`**
- **Parameters**:
  - `partner-a` (principal) - First partner
  - `partner-b` (principal) - Second partner
  - `collaboration-type` (string-ascii 50) - Type of collaboration
  - `description` (string-utf8 500) - Proposal description
- **Returns**: `(response uint uint)` - Returns proposal ID on success
- **Description**: Create a partnership proposal between two artists
- **Requirements**:
  - Proposer must have at least 100 reputation
  - Both partners must be registered artists
- **Errors**:
  - `err-insufficient-reputation (u107)` if proposer lacks reputation
  - `err-not-found (u101)` if either artist not registered

**`vote-on-partnership`**
- **Parameters**: `proposal-id` (uint), `vote-for` (bool)
- **Returns**: `(response bool uint)`
- **Description**: Cast a weighted vote on a partnership proposal
- **Requirements**: Voting period must be active
- **Errors**:
  - `err-already-voted (u106)` if user already voted
  - `err-voting-closed (u104)` if voting period ended
  - `err-not-found (u101)` if proposal doesn't exist

**`execute-partnership-proposal`**
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(response bool uint)` - Returns approval status
- **Description**: Execute a partnership proposal after voting period ends
- **Effects**:
  - Creates active partnership if votes-for > votes-against
  - Awards 25 reputation to proposer if approved
- **Requirements**: Voting period must have ended
- **Errors**:
  - `err-voting-active (u105)` if voting still ongoing
  - `err-invalid-proposal (u108)` if already executed
  - `err-not-found (u101)` if proposal doesn't exist

**`deactivate-partnership`**
- **Parameters**: `partner-a` (principal), `partner-b` (principal)
- **Returns**: `(response bool uint)`
- **Description**: Deactivate an existing partnership
- **Requirements**: Caller must be either partner-a or partner-b
- **Errors**:
  - `err-unauthorized (u103)` if caller is not a partner
  - `err-not-found (u101)` if partnership doesn't exist

### Read-Only Functions

**`get-artist`**
- **Parameters**: `artist` (principal)
- **Returns**: `(optional artist-data)`
- **Description**: Retrieve artist profile data

**`get-reputation`**
- **Parameters**: `member` (principal)
- **Returns**: `(response uint uint)`
- **Description**: Get member's reputation score

**`get-booking-proposal`**
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(optional booking-proposal)`
- **Description**: Retrieve booking proposal details

**`get-partnership-proposal`**
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(optional partnership-proposal)`
- **Description**: Retrieve partnership proposal details

**`get-partnership`**
- **Parameters**: `partner-a` (principal), `partner-b` (principal)
- **Returns**: `(optional partnership-data)`
- **Description**: Get partnership status and details

**`has-voted-on-booking`**
- **Parameters**: `proposal-id` (uint), `voter` (principal)
- **Returns**: `bool`
- **Description**: Check if a user has voted on a booking proposal

**`has-voted-on-partnership`**
- **Parameters**: `proposal-id` (uint), `voter` (principal)
- **Returns**: `bool`
- **Description**: Check if a user has voted on a partnership proposal

**`get-proposal-nonce`**
- **Returns**: `(response uint uint)`
- **Description**: Get the current proposal counter

**`get-contract-owner`**
- **Returns**: `(response principal uint)`
- **Description**: Get the contract owner's principal

## Deployment Guide

### Using Clarinet

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[contracts.CollaborDAO]
path = "contracts/CollaborDAO.clar"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p <deployment-plan>
```

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p <deployment-plan>
```

### Using Stacks CLI

1. Build the contract:
```bash
clarinet check
```

2. Deploy using Stacks CLI:
```bash
stx deploy_contract CollaborDAO ./contracts/CollaborDAO.clar --testnet
```

### Post-Deployment Steps

1. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)
2. Initialize contract owner permissions
3. Award initial reputation to founding members using `award-reputation`
4. Register initial artists using `register-artist`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-found | Requested resource not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-unauthorized | Caller lacks required authorization |
| u104 | err-voting-closed | Voting period has ended |
| u105 | err-voting-active | Voting period still ongoing |
| u106 | err-already-voted | User has already voted on this proposal |
| u107 | err-insufficient-reputation | User lacks required reputation |
| u108 | err-invalid-proposal | Proposal is invalid or already executed |

## Security Notes

### Access Control

- **Contract Owner**: Only the contract deployer can award reputation points directly
- **Artist Registration**: Open to all users, self-service registration
- **Proposal Creation**: Restricted to members with 100+ reputation points
- **Voting**: Open to all users with minimum 10 reputation (default)
- **Partnership Deactivation**: Only partners can deactivate their own partnerships

### Best Practices

1. **Reputation Management**:
   - Be cautious when awarding reputation as it affects governance power
   - Monitor reputation distribution to prevent centralization
   - Consider implementing reputation decay for long-term fairness

2. **Proposal Validation**:
   - Always verify artist registration before creating proposals
   - Ensure voting periods are appropriate for community engagement
   - Review budget amounts for reasonableness

3. **Voting Integrity**:
   - One vote per user per proposal (enforced by contract)
   - Votes are weighted by reputation to reward active participants
   - No vote changes allowed once cast

4. **Double-Execution Prevention**:
   - Proposals can only be executed once (checked via `executed` flag)
   - Execution requires voting period completion

### Known Limitations

1. **No Vote Delegation**: Users cannot delegate their voting power to others
2. **Fixed Voting Duration**: All proposals use the same 1440-block voting period
3. **No Proposal Cancellation**: Proposals cannot be canceled once created
4. **Simple Majority**: Approval requires only votes-for > votes-against (no quorum)
5. **No Reputation Decay**: Reputation points persist indefinitely
6. **Single Vote**: Voters cannot change their vote after casting

### Audit Recommendations

- Conduct formal verification of critical functions before mainnet deployment
- Test edge cases for reputation overflow scenarios
- Verify voting power calculations under various reputation distributions
- Test proposal execution timing and block height edge cases
- Review partnership key ordering (partner-a vs partner-b) for consistency

## License

ISC

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests: `npm test`
5. Submit a pull request

## Support

For issues, questions, or contributions, please open an issue in the repository.
