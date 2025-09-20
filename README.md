# DesignChoice

A community-driven selection system for visual arts and creative project awards built on the Stacks blockchain using Clarity smart contracts.

## Overview

DesignChoice enables communities to submit, vote on, and award creative projects through a decentralized governance system. The platform features reputation-based voting weights, ensuring that experienced community members have greater influence while still allowing new participants to contribute.

## Features

- **Project Submission**: Artists and creators can submit their projects with title, description, and category
- **Reputation-Based Voting**: Community members vote with weight proportional to their reputation
- **Award System**: Contract owners can create awards and distribute them to winning projects
- **Automatic Reputation Growth**: Users gain reputation by participating in voting and receiving awards
- **Time-Limited Voting**: Voting periods are configurable and automatically enforced
- **Project Status Tracking**: Projects progress through "active", "closed", and "awarded" states

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Contract**: `DesignChoice.clar`

### Core Data Structures

- **Projects**: Store project metadata, voting statistics, and status
- **User Reputation**: Track community member reputation scores
- **Votes**: Record individual votes with weights and timestamps
- **Awards**: Define available prizes and their criteria
- **Project Awards**: Track which projects have received awards

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (for testing and deployment scripts)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DesignChoice
```

2. Navigate to the contract directory:
```bash
cd DesignChoice_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Submitting a Project

```clarity
(contract-call? .DesignChoice submit-project
  "Digital Art Collection"
  "A series of NFT artworks exploring digital identity"
  "Digital Art")
```

### Voting on a Project

```clarity
(contract-call? .DesignChoice vote-on-project u1)
```

### Creating an Award (Owner Only)

```clarity
(contract-call? .DesignChoice create-award
  "Best Digital Art 2024"
  "Annual award for outstanding digital artwork"
  u1000)
```

### Awarding a Project (Owner Only)

```clarity
(contract-call? .DesignChoice award-project u1 u1)
```

## Contract Functions

### Public Functions

#### `submit-project`
Submits a new project for community voting.
- **Parameters**: `title` (string-ascii 100), `description` (string-ascii 500), `category` (string-ascii 50)
- **Returns**: Project ID on success
- **Requirements**: Non-empty title, description, and category

#### `vote-on-project`
Casts a reputation-weighted vote on a project.
- **Parameters**: `project-id` (uint)
- **Returns**: Boolean success indicator
- **Requirements**:
  - Sufficient reputation (minimum 10)
  - Voting period still active
  - No previous vote on this project

#### `create-award`
Creates a new award (owner only).
- **Parameters**: `name` (string-ascii 100), `description` (string-ascii 300), `prize-amount` (uint)
- **Returns**: Award ID on success
- **Requirements**: Contract owner privileges

#### `award-project`
Awards a specific project (owner only).
- **Parameters**: `project-id` (uint), `award-id` (uint)
- **Returns**: Boolean success indicator
- **Requirements**: Contract owner privileges, active award, active project

#### `close-voting`
Manually closes voting on a project (owner only).
- **Parameters**: `project-id` (uint)
- **Returns**: Boolean success indicator

#### `boost-user-reputation`
Manually increases user reputation (owner only).
- **Parameters**: `user` (principal), `amount` (uint)
- **Returns**: Boolean success indicator

### Read-Only Functions

#### `get-project`
Retrieves project details by ID.

#### `get-user-reputation`
Gets a user's current reputation score.

#### `get-vote`
Retrieves vote details for a specific project and voter.

#### `get-award`
Gets award details by ID.

#### `get-project-award`
Checks if a project received a specific award.

#### `can-user-vote`
Determines if a user has sufficient reputation to vote.

### Configuration Functions

#### `get-voting-period`
Returns current voting period in blocks (default: 144 blocks ≈ 24 hours).

#### `get-min-reputation-to-vote`
Returns minimum reputation required to vote (default: 10).

## Deployment

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Test functions:
```clarity
(contract-call? .DesignChoice submit-project "Test Project" "Description" "Category")
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy with production settings:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Considerations

### Access Control
- Critical functions (`create-award`, `award-project`, `close-voting`, `boost-user-reputation`) are restricted to contract owner
- Contract owner is set to the deploying address and cannot be changed

### Voting Integrity
- Users can only vote once per project
- Voting periods are enforced automatically
- Minimum reputation requirements prevent spam voting
- Vote weights are based on reputation, preventing Sybil attacks

### Reputation System
- Reputation increases gradually through participation
- Significant reputation boost (50 points) awarded for receiving project awards
- Reputation cannot be decreased (prevents gaming)

### Input Validation
- All string inputs are length-validated
- Numeric inputs are checked for positive values
- Project and award existence is verified before operations

### Known Limitations
- Contract owner has significant control over the system
- Reputation system is inflationary (only increases)
- No mechanism for dispute resolution
- Voting weights have no upper bound

## Error Codes

- `u100`: Owner-only function called by non-owner
- `u101`: Requested item not found
- `u102`: Item already exists
- `u103`: Unauthorized operation
- `u104`: Invalid input parameters
- `u105`: Voting period has ended
- `u106`: User has already voted on this project
- `u107`: Insufficient reputation to vote

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes and test thoroughly
4. Submit a pull request with detailed description

## License

This project is open source. See LICENSE file for details.

## Support

For questions and support, please open an issue in the repository or contact the development team.