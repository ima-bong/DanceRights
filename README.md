# DanceRights

A decentralized smart contract registry for tokenizing dance choreography ownership and managing performance rights on the Stacks blockchain.

## Description

DanceRights enables choreographers to register their dance works as on-chain assets, manage ownership rights, and handle performance licensing with automated royalty distributions. The contract provides a comprehensive system for protecting intellectual property rights in dance while facilitating transparent and fair compensation for creators.

## Features

- **Choreography Registration**: Register dance works with metadata stored on IPFS
- **NFT Ownership**: Each choreography is represented as a unique on-chain asset
- **Marketplace Functionality**: List and sell choreography ownership rights
- **Performance Licensing**: Purchase time-limited licenses to perform registered choreographies
- **Automated Royalties**: Built-in royalty distribution system for original creators
- **License Management**: Track and revoke performance licenses
- **Earnings Tracking**: Monitor total royalty earnings for choreographers
- **Platform Fees**: Configurable platform fee mechanism for sustainability

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Name**: DanceRights
- **Network Support**: Mainnet, Testnet, Devnet

### Key Parameters

- **Default Royalty**: 5% (500 basis points)
- **Platform Fee**: 2.5% (250 basis points, adjustable up to 10%)
- **Maximum Royalty**: 50% (5000 basis points)
- **Base License Fee**: 0.1 STX per 1000 blocks (approximately 1 week)

### Data Structures

**Choreography Registry**
- Owner address
- Title (max 100 ASCII characters)
- Description (max 500 UTF-8 characters)
- IPFS hash (64 characters)
- Creation date (block height)
- Royalty percentage
- Sale status and price

**Performance Licenses**
- Choreography ID reference
- Licensee address
- Start and end block heights
- License fee amount
- Active status

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (v14 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DanceRights
```

2. Navigate to the contract directory:
```bash
cd DanceRights_contract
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

### Registering a Choreography

```clarity
(contract-call? .DanceRights register-choreography
    "Swan Lake Variation"
    "Classical ballet variation from Act 2"
    "QmX7Kd9fJ8hG2sD4fL9mN3pQ5rT6vW8xY0zA1bC2dE3fG4h"
    u500  ;; 5% royalty
)
```

### Listing for Sale

```clarity
(contract-call? .DanceRights list-for-sale
    u1       ;; choreography-id
    u1000000 ;; price in microstacks (1 STX)
)
```

### Purchasing Choreography Ownership

```clarity
(contract-call? .DanceRights purchase-choreography u1)
```

### Purchasing a Performance License

```clarity
(contract-call? .DanceRights purchase-license
    u1    ;; choreography-id
    u7000 ;; duration in blocks (~1 week)
)
```

### Updating Choreography Metadata

```clarity
(contract-call? .DanceRights update-choreography
    u1
    "Swan Lake Variation - Updated"
    "Revised classical ballet variation"
    "QmNewHash..."
)
```

### Querying Choreography Details

```clarity
(contract-call? .DanceRights get-choreography u1)
```

### Checking License Validity

```clarity
(contract-call? .DanceRights is-license-valid u1)
```

### Viewing Royalty Earnings

```clarity
(contract-call? .DanceRights get-royalty-earnings 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Choreography Management

**register-choreography**
- Registers a new dance choreography as an NFT
- Parameters: title, description, ipfs-hash, royalty-percentage
- Returns: choreography-id
- Constraints: Royalty must be <= 50%

**update-choreography**
- Updates metadata for an existing choreography
- Parameters: choreography-id, title, description, ipfs-hash
- Authorization: Owner only

**list-for-sale**
- Lists a choreography for sale
- Parameters: choreography-id, price
- Authorization: Owner only
- Constraints: Price must be > 0

**unlist-from-sale**
- Removes a choreography from sale
- Parameters: choreography-id
- Authorization: Owner only

**purchase-choreography**
- Purchases ownership of a listed choreography
- Parameters: choreography-id
- Transfers: Payment to seller (minus platform fee)
- Side effects: Updates ownership, removes from sale

#### License Management

**purchase-license**
- Purchases a time-limited performance license
- Parameters: choreography-id, duration-blocks
- Returns: license-id
- Fee calculation: Base fee (0.1 STX) * duration / 1000 blocks
- Distributions: Platform fee, royalty, owner payment

**revoke-license**
- Deactivates a performance license
- Parameters: license-id
- Authorization: Choreography owner only

#### Admin Functions

**set-platform-fee**
- Updates the platform fee percentage
- Parameters: new-fee-bps (basis points)
- Authorization: Contract owner only
- Constraints: Maximum 10% (1000 basis points)

### Read-Only Functions

**get-choreography** - Retrieves choreography details by ID

**get-license** - Retrieves license details by ID

**is-license-valid** - Checks if a license is active and not expired

**owns-choreography** - Verifies ownership of a choreography

**get-royalty-earnings** - Returns total royalty earnings for an address

**get-total-choreographies** - Returns the total number of registered choreographies

**get-total-licenses** - Returns the total number of issued licenses

**get-platform-fee-bps** - Returns the current platform fee in basis points

## Deployment Guide

### Development Network (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Ensure you have testnet STX in your wallet

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Ensure you have sufficient STX for deployment fees

3. Audit the contract thoroughly before deployment

4. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

5. Verify the deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. Verify contract deployment on the Stacks explorer
2. Test all critical functions with small amounts
3. Document the deployed contract address
4. Set up monitoring for contract events
5. Announce the deployment to the community

## Security Notes

### Access Control

- Only choreography owners can update metadata, list for sale, and revoke licenses
- Only the contract owner can modify platform fees
- License purchases require payment verification
- Ownership transfers are atomic with payment

### Input Validation

- Royalty percentages are capped at 50% (5000 basis points)
- Platform fees are limited to 10% (1000 basis points)
- Sale prices must be greater than zero
- License durations must be positive values
- All string inputs have defined length limits

### Financial Security

- All STX transfers include error handling
- Platform fees and royalties are calculated separately to prevent overflow
- Failed transfers revert the entire transaction
- Users cannot purchase their own choreographies or licenses

### Best Practices

1. **IPFS Storage**: Store large media files on IPFS and only reference hashes on-chain
2. **Metadata Verification**: Verify IPFS content matches choreography description before purchase
3. **License Duration**: Calculate appropriate license durations based on performance needs
4. **Gas Costs**: Be aware of transaction costs, especially for frequent operations
5. **Royalty Settings**: Choose appropriate royalty percentages (typical range: 2.5-10%)

### Known Limitations

- License enumeration is not directly supported; use off-chain indexing
- No built-in dispute resolution mechanism
- Block-based time measurements may vary (~10 minutes per block on average)
- No fractional ownership support in current version
- Metadata updates do not preserve history on-chain

### Audit Recommendations

Before mainnet deployment, consider:
- Third-party security audit
- Economic model review
- Load testing with multiple concurrent users
- Review of edge cases in payment calculations
- Analysis of potential front-running scenarios

## Error Codes

- `u100` - ERR-NOT-AUTHORIZED: Unauthorized action
- `u101` - ERR-NOT-FOUND: Resource not found
- `u102` - ERR-ALREADY-EXISTS: Resource already exists
- `u103` - ERR-INVALID-PRICE: Invalid price value
- `u104` - ERR-INSUFFICIENT-FUNDS: Insufficient funds
- `u105` - ERR-LICENSE-EXPIRED: License has expired
- `u106` - ERR-INVALID-DURATION: Invalid duration value
- `u107` - ERR-TRANSFER-FAILED: STX transfer failed

## License

This project is provided as-is for educational and commercial use. Review the license terms before deployment.

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the development team.

## Version

Current version: 1.0.0
