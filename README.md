# IdentityLayer

A decentralized identity management and privacy-preserving smart contract built on the Stacks blockchain using Clarity. IdentityLayer enables users to create self-sovereign digital identities, manage verifiable credentials, and maintain granular control over their privacy settings with selective disclosure capabilities.

## Overview

IdentityLayer provides a comprehensive identity infrastructure that empowers individuals with complete control over their digital identity and credentials. The system implements privacy-by-design principles, allowing users to decide who can access their information while maintaining interoperability with authorized verifiers.

## Features

### Identity Management
- **Decentralized Identity (DID) Creation**: Users can create unique decentralized identifiers with associated metadata
- **Identity Updates**: Ability to update identity metadata while preserving the core identity
- **Active Status Control**: Identities can be managed with active/inactive states
- **Block-Height Timestamping**: All identity operations are timestamped using Stacks block height

### Credential System
- **Verifiable Credentials**: Issue cryptographically verifiable credentials to identity holders
- **Multiple Credential Types**: Support for various credential types (education, employment, certifications, etc.)
- **Credential Lifecycle Management**: Full lifecycle support including issuance, verification, and revocation
- **Expiration Support**: Optional expiration dates for time-bound credentials
- **Credential Ownership Tracking**: Indexed mapping of users to their credentials
- **Dual Revocation Authority**: Both issuers and owners can revoke credentials

### Privacy Controls
- **Granular Privacy Settings**: Configure identity visibility as public or private
- **Verifier Permissions**: Control whether authorized verifiers can access identity data
- **Selective Disclosure**: Grant specific access permissions to individual viewers
- **Access Permission Management**: Define who can view identity information and credentials
- **Permission Revocation**: Ability to revoke previously granted access at any time

### Verification System
- **Authorized Verifier Registry**: Contract owner can designate trusted verification entities
- **Credential Verification**: Authorized verifiers can validate and attest to credentials
- **Verification Records**: Permanent on-chain records of verification activities
- **Verifier Status Management**: Enable or disable verifiers as needed

### Security Features
- **Ownership Verification**: All operations verify caller permissions
- **Revocation Protection**: Prevents operations on revoked credentials
- **Expiration Checking**: Automatic validation of credential expiration status
- **Authorization Layers**: Multi-level authorization for different operations

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Smart Contract Details
- **Contract Name**: IdentityLayer
- **Version**: 1.0.0
- **Clarity Version**: 3

### Data Structures

#### Identity Record
```clarity
{
    did: (string-ascii 128),           // Decentralized Identifier
    created-at: uint,                  // Block height at creation
    updated-at: uint,                  // Block height of last update
    is-active: bool,                   // Active status flag
    metadata-hash: (string-ascii 64)   // IPFS or content hash
}
```

#### Credential Record
```clarity
{
    owner: principal,                   // Credential holder
    issuer: principal,                  // Credential issuer
    credential-type: (string-ascii 64), // Type of credential
    credential-hash: (string-ascii 64), // Hash of credential data
    issued-at: uint,                    // Issuance block height
    expires-at: (optional uint),        // Optional expiration
    is-revoked: bool,                   // Revocation status
    revoked-at: (optional uint)         // Revocation timestamp
}
```

#### Privacy Settings
```clarity
{
    is-public: bool,          // Public visibility flag
    allow-verifiers: bool     // Allow authorized verifiers access
}
```

#### Access Permissions
```clarity
{
    can-view-identity: bool,     // Permission to view identity
    can-view-credentials: bool,  // Permission to view credentials
    granted-at: uint             // Grant timestamp
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required authorization |
| u101 | ERR-IDENTITY-EXISTS | Identity already exists for this principal |
| u102 | ERR-IDENTITY-NOT-FOUND | Identity does not exist |
| u103 | ERR-CREDENTIAL-NOT-FOUND | Credential does not exist |
| u104 | ERR-ALREADY-VERIFIED | Credential already verified |
| u105 | ERR-NOT-VERIFIER | Caller is not an authorized verifier |
| u106 | ERR-CREDENTIAL-REVOKED | Credential has been revoked |
| u107 | ERR-INVALID-PERMISSION | Invalid permission settings |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd IdentityLayer
```

2. Navigate to the contract directory:
```bash
cd IdentityLayer_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Creating an Identity

```clarity
;; Create a new decentralized identity
(contract-call? .IdentityLayer create-identity
    "did:stack:example123456789"
    "QmXyZ...abc123")
```

### Issuing a Credential

```clarity
;; Issue a credential to a user
(contract-call? .IdentityLayer issue-credential
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "university-degree"
    "QmABC...def456"
    (some u52560))  ;; Expires in ~1 year (assuming 10 min blocks)
```

### Updating Privacy Settings

```clarity
;; Configure privacy settings
(contract-call? .IdentityLayer update-privacy-settings
    false  ;; Not public
    true)  ;; Allow authorized verifiers
```

### Granting Access

```clarity
;; Grant specific access to a viewer
(contract-call? .IdentityLayer grant-access
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    true   ;; Can view identity
    true)  ;; Can view credentials
```

### Verifying a Credential

```clarity
;; Verify a credential (must be an authorized verifier)
(contract-call? .IdentityLayer verify-credential
    u0     ;; Credential ID
    true)  ;; Verification result
```

### Reading Identity Information

```clarity
;; Get identity details
(contract-call? .IdentityLayer get-identity
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if credential is valid
(contract-call? .IdentityLayer is-credential-valid u0)

;; Get credential count
(contract-call? .IdentityLayer get-credential-count)
```

## Contract Functions Documentation

### Public Functions

#### Identity Management

**create-identity**
```clarity
(define-public (create-identity (did (string-ascii 128)) (metadata-hash (string-ascii 64)))
```
Creates a new decentralized identity for the caller. Sets default privacy settings to private with verifier access enabled.

**update-identity**
```clarity
(define-public (update-identity (metadata-hash (string-ascii 64)))
```
Updates the metadata hash for the caller's existing identity. Updates the timestamp to current block height.

#### Credential Operations

**issue-credential**
```clarity
(define-public (issue-credential (recipient principal) (credential-type (string-ascii 64))
                                 (credential-hash (string-ascii 64)) (expires-at (optional uint)))
```
Issues a new verifiable credential to a recipient. Recipient must have an existing identity. Returns the credential ID.

**revoke-credential**
```clarity
(define-public (revoke-credential (credential-id uint))
```
Revokes a credential. Can be called by either the issuer or the credential owner. Sets revocation timestamp.

#### Privacy Management

**update-privacy-settings**
```clarity
(define-public (update-privacy-settings (is-public bool) (allow-verifiers bool))
```
Updates privacy settings for the caller's identity. Controls public visibility and verifier access.

**grant-access**
```clarity
(define-public (grant-access (viewer principal) (view-identity bool) (view-credentials bool))
```
Grants granular access permissions to a specific viewer for identity and credential information.

**revoke-access**
```clarity
(define-public (revoke-access (viewer principal))
```
Revokes all previously granted access permissions for a specific viewer.

#### Verifier Management

**add-verifier**
```clarity
(define-public (add-verifier (verifier principal) (name (string-ascii 64)))
```
Adds an authorized verifier to the system. Only callable by the contract owner.

**remove-verifier**
```clarity
(define-public (remove-verifier (verifier principal))
```
Deactivates an authorized verifier. Only callable by the contract owner.

**verify-credential**
```clarity
(define-public (verify-credential (credential-id uint) (is-valid bool))
```
Records a verification for a credential. Only callable by active authorized verifiers. Cannot verify revoked credentials.

### Read-Only Functions

**get-identity**
```clarity
(define-read-only (get-identity (user principal))
```
Retrieves identity information for a given principal.

**get-credential**
```clarity
(define-read-only (get-credential (credential-id uint))
```
Retrieves credential details by credential ID.

**get-privacy-settings**
```clarity
(define-read-only (get-privacy-settings (user principal))
```
Retrieves privacy settings for a given principal.

**has-access**
```clarity
(define-read-only (has-access (owner principal) (viewer principal))
```
Checks if a viewer has been granted access permissions to an owner's data.

**is-authorized-verifier**
```clarity
(define-read-only (is-authorized-verifier (verifier principal))
```
Checks if a principal is an active authorized verifier.

**get-verification**
```clarity
(define-read-only (get-verification (credential-id uint) (verifier principal))
```
Retrieves verification record for a specific credential and verifier combination.

**owns-credential**
```clarity
(define-read-only (owns-credential (owner principal) (credential-id uint))
```
Checks if a principal owns a specific credential.

**get-identity-count**
```clarity
(define-read-only (get-identity-count)
```
Returns the total number of identities created.

**get-credential-count**
```clarity
(define-read-only (get-credential-count)
```
Returns the total number of credentials issued.

**is-credential-valid**
```clarity
(define-read-only (is-credential-valid (credential-id uint))
```
Checks if a credential is valid (not revoked and not expired).

## Testing

### Run Tests

```bash
npm test
```

### Run Tests with Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

## Deployment Guide

### Local Development Network

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .IdentityLayer ...)
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify the deployment:
```bash
clarinet contract-call <contract-id> get-identity-count --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update configuration for mainnet in `Clarinet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize the contract:
   - Add initial authorized verifiers
   - Document contract address for integrations

## Security Considerations

### Access Control
- The contract owner has exclusive rights to manage authorized verifiers
- Identity owners have full control over their own identities and access permissions
- Both credential issuers and owners can revoke credentials

### Privacy by Design
- Identities are private by default
- Users must explicitly grant access to viewers
- Privacy settings provide layered control mechanisms

### Data Integrity
- All sensitive data is stored as cryptographic hashes
- Actual credential data should be stored off-chain (IPFS recommended)
- On-chain data serves as verifiable proof and metadata

### Best Practices
- Always verify identity existence before issuing credentials
- Store credential data off-chain and only reference hashes on-chain
- Regularly audit authorized verifier list
- Implement proper key management for contract owner
- Use appropriate expiration dates for time-sensitive credentials
- Monitor for revoked credentials before accepting them

### Limitations
- The contract does not implement access control checks in read-only functions
- Privacy enforcement relies on off-chain applications respecting on-chain permissions
- No automatic credential expiration enforcement (checked via read-only function)

## Architecture

### On-Chain Storage
- Identity metadata hashes
- Credential metadata and hashes
- Privacy settings and permissions
- Verification records
- Authorized verifier registry

### Off-Chain Storage (Recommended)
- Full identity documents
- Detailed credential data
- Supporting documentation
- Encryption keys (managed by users)

### Integration Points
- IPFS or similar decentralized storage for credential data
- Wallet applications for identity management
- Verifier applications for credential verification
- DApp integrations for identity-gated access

## Development

### Project Structure
```
IdentityLayer/
├── IdentityLayer_contract/
│   ├── contracts/
│   │   └── IdentityLayer.clar
│   ├── tests/
│   ├── settings/
│   ├── Clarinet.toml
│   ├── package.json
│   └── vitest.config.js
└── README.md
```

### Contributing
Contributions are welcome. Please ensure:
- All tests pass before submitting
- Code follows Clarity best practices
- Security considerations are addressed
- Documentation is updated accordingly

## License

ISC

## Version History

### 1.0.0 (Current)
- Initial release
- Core identity management functionality
- Credential issuance and verification system
- Privacy controls and access management
- Authorized verifier system

## Support

For issues, questions, or contributions, please refer to the project repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Developed with Clarinet development tools and testing framework.
