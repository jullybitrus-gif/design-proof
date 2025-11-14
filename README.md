
## Overview

DesignProof is a decentralized smart contract system built on Stacks blockchain that provides immutable proof of design ownership. It enables designers, artists, and creators to register their work on-chain with timestamped verification, establishing irrefutable evidence of creation dates and ownership to prevent plagiarism disputes.

## Problem Statement

In the digital design industry, proving original authorship and creation dates is challenging. Disputes over design ownership are common, and traditional methods of establishing proof (emails, file metadata) can be easily manipulated. DesignProof solves this by creating tamper-proof, timestamped records of design registration on the blockchain.

## Key Features

### Design Registration
- Register designs with unique identifiers and cryptographic hashes
- Store metadata including title, description, and category
- Automatic timestamping at block height
- Support for design file hashes (SHA-256) for verification

### Ownership Management
- Immutable ownership records
- Transfer designs to new owners with full audit trail
- Query ownership history and current owner
- Multi-design portfolio tracking per creator

### Verification System
- Verify design authenticity by comparing file hashes
- Public verification accessible to anyone
- Check registration timestamps
- Validate ownership claims

### License Management
- Attach license types to registered designs
- Update licensing terms when needed
- Track license changes over time
- Support for various license models (commercial, personal, open)

### Dispute Prevention
- Chronological proof of creation
- Immutable registration records
- Public verification mechanism
- Historical ownership tracking

## Technical Architecture

### Data Structures

**Design Record**
- Design ID (unique identifier)
- Owner (principal address)
- Design hash (SHA-256)
- Title and description
- Category classification
- Registration block height
- License type
- Active status

**Ownership History**
- Transfer records
- Previous and new owners
- Transfer timestamps

### Core Functions

1. **register-design** - Register new design with metadata
2. **transfer-design** - Transfer ownership to another address
3. **update-license** - Modify licensing terms
4. **verify-design** - Validate design authenticity
5. **get-design-info** - Retrieve complete design record
6. **get-owner-designs** - List all designs by owner
7. **deactivate-design** - Mark design as inactive (ownership retained)

## Usage

### Registering a Design

```clarity
(contract-call? .design-proof register-design 
  "My Original Logo Design"
  "Corporate branding logo with unique geometric patterns"
  "Logo Design"
  0x1a2b3c4d5e6f... ;; SHA-256 hash of design file
  "Commercial License")
```

### Verifying Design Ownership

```clarity
(contract-call? .design-proof verify-design u1 0x1a2b3c4d5e6f...)
```

### Transferring Design Rights

```clarity
(contract-call? .design-proof transfer-design u1 'SP2ABC...)
```

## Use Cases

1. **Freelance Designers** - Protect portfolio work and establish creation dates
2. **Design Agencies** - Register client work before delivery
3. **Artists** - Prove original authorship of digital artwork
4. **Product Designers** - Document design iterations and ownership
5. **Legal Teams** - Provide blockchain evidence in IP disputes

## Security Features

- Only design owners can transfer or modify their registrations
- Design hashes are immutable after registration
- All operations are publicly auditable
- Registration timestamps cannot be backdated

## Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project
cd design-proof

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## Contract Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Contract Name**: design-proof
- **Version**: 1.0.0

## Development

### Prerequisites
- Clarinet CLI
- Node.js (for testing)
- Stacks wallet for deployment

### Testing
```bash
clarinet check
clarinet test
```

## Future Enhancements

- Design collection/portfolio management
- Collaborative design ownership
- Royalty tracking for design usage
- Integration with IPFS for file storage
- Design version control system

## License

This smart contract is provided as-is for design registration purposes.

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Support

For questions or issues, please refer to the contract documentation or submit an issue.
