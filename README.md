# GlowProof

A protocol that tokenizes cosmetic ingredient lists and testing data, securing on-chain verification of product claims on the Stacks blockchain.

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

GlowProof is a Clarity smart contract that enables cosmetic brands to register their products on-chain, store ingredient lists and testing data, and obtain verifiable certifications from authorized third-party verifiers. The protocol creates transparency and trust in the cosmetics industry by providing immutable records of product claims such as "organic," "cruelty-free," or "vegan."

When a product is verified, the owner receives an NFT certificate that serves as proof of verification, which can be transferred along with product ownership.

## Features

### Product Registration
- Register cosmetic products with name, brand, and ingredient hash
- Store detailed ingredient lists with concentration data and allergen information
- Track product creation timestamps via block height

### Testing Data Management
- Record laboratory testing results on-chain
- Store test type, date, lab name, and result hashes
- Maintain pass/fail status and additional notes

### Verification System
- Admin-controlled verifier registration
- Authorized verifiers can certify products and individual claims
- Verifier activity tracking with verification counts
- Ability to deactivate verifiers when needed

### Claims Management
- Add multiple claims per product (e.g., organic, cruelty-free, vegan)
- Each claim stores evidence hash for off-chain verification
- Individual claim verification by authorized parties

### NFT Certificates
- Automatic NFT minting upon product verification
- Certificate transfers with product ownership
- On-chain proof of verification status

## Technical Specifications

| Specification | Details |
|---------------|---------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Contract Version | 1.0.0 |
| NFT Standard | SIP-009 Compatible |

### Data Structures

**Products Map**
- Owner principal
- Product name (100 ASCII characters max)
- Brand name (100 ASCII characters max)
- Ingredient hash (32-byte buffer)
- Creation block height
- Verification status
- Verifier principal

**Ingredient Lists Map**
- Ingredients (2000 UTF-8 characters max)
- Concentration data (500 UTF-8 characters max)
- Allergens (500 UTF-8 characters max)

**Testing Data Map**
- Test type (100 ASCII characters max)
- Test date (block height)
- Lab name (100 ASCII characters max)
- Result hash (32-byte buffer)
- Pass/fail boolean
- Notes (500 UTF-8 characters max)

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-unauthorized | Caller not authorized |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-input | Invalid input parameters |
| u105 | err-not-verified | Product not verified |
| u106 | err-already-verified | Product/claim already verified |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0.0 or higher
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)
- Node.js v16+ (for testing utilities)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/GlowProof.git
cd GlowProof
```

2. Navigate to the contract directory:
```bash
cd GlowProof_contract
```

3. Install Clarinet dependencies:
```bash
clarinet requirements
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Register a New Product

```clarity
;; Register a cosmetic product
(contract-call? .GlowProof register-product
    "Hydrating Face Serum"
    "GlowBrand"
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)
;; Returns: (ok u1) - the product ID
```

### Add Ingredient List

```clarity
;; Add detailed ingredients to product ID 1
(contract-call? .GlowProof add-ingredient-list
    u1
    u"Aqua, Glycerin, Hyaluronic Acid, Niacinamide, Vitamin E"
    u"Glycerin: 5%, Hyaluronic Acid: 1%, Niacinamide: 2%"
    u"None"
)
```

### Add Testing Data

```clarity
;; Add lab testing results
(contract-call? .GlowProof add-testing-data
    u1
    "Dermatological Safety Test"
    u100000  ;; block height as test date
    "SGS Laboratory"
    0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890
    true
    u"All safety parameters within acceptable limits"
)
```

### Register a Verifier (Admin Only)

```clarity
;; Register an authorized verifier
(contract-call? .GlowProof register-verifier
    'ST1VERIFIER123...
    "EcoCert International"
    "Organic Certification"
)
```

### Verify a Product (Verifier Only)

```clarity
;; Verify a product - mints NFT certificate to product owner
(contract-call? .GlowProof verify-product u1)
```

### Add and Verify Claims

```clarity
;; Add a claim to product
(contract-call? .GlowProof add-product-claim
    u1
    "cruelty-free"
    u"Product not tested on animals at any stage of development"
    0xfedcba0987654321fedcba0987654321fedcba0987654321fedcba0987654321
)
;; Returns: (ok u1) - the claim ID

;; Verify the claim (verifier only)
(contract-call? .GlowProof verify-claim u1 u1)
```

### Query Product Information

```clarity
;; Get product details
(contract-call? .GlowProof get-product u1)

;; Check verification status
(contract-call? .GlowProof is-product-verified u1)

;; Get ingredient list
(contract-call? .GlowProof get-ingredient-list u1)

;; Get testing data
(contract-call? .GlowProof get-testing-data u1)

;; Get total registered products
(contract-call? .GlowProof get-total-products)
```

### Transfer Product Ownership

```clarity
;; Transfer product and associated NFT certificate
(contract-call? .GlowProof transfer-product u1 'ST1NEWOWNER...)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-product` | name, brand, ingredient-hash | Register a new cosmetic product |
| `add-ingredient-list` | product-id, ingredients, concentration-data, allergens | Add detailed ingredient information |
| `add-testing-data` | product-id, test-type, test-date, lab-name, result-hash, passed, notes | Record testing results |
| `register-verifier` | verifier-address, name, certification-type | Register an authorized verifier (admin only) |
| `verify-product` | product-id | Verify a product and mint NFT certificate (verifier only) |
| `add-product-claim` | product-id, claim-type, description, evidence-hash | Add a claim to a product |
| `verify-claim` | product-id, claim-id | Verify a specific claim (verifier only) |
| `deactivate-verifier` | verifier-address | Deactivate a verifier (admin only) |
| `transfer-product` | product-id, new-owner | Transfer product ownership |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-product` | product-id | Product details or none |
| `get-ingredient-list` | product-id | Ingredient data or none |
| `get-testing-data` | product-id | Testing data or none |
| `get-verifier` | verifier-address | Verifier information or none |
| `get-product-claim` | product-id, claim-id | Claim details or none |
| `get-product-claim-count` | product-id | Number of claims for product |
| `is-product-verified` | product-id | Verification status boolean |
| `get-total-products` | - | Total registered product count |
| `get-certificate-owner` | product-id | NFT certificate owner or none |
| `is-active-verifier` | address | Whether address is active verifier |

## Deployment Guide

### Local Development

1. Start the Clarinet console:
```bash
cd GlowProof_contract
clarinet console
```

2. Run tests:
```bash
clarinet test
```

### Testnet Deployment

1. Configure your Stacks wallet and ensure you have testnet STX.

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:
```bash
clarinet deployments apply --testnet
```

4. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet).

### Mainnet Deployment

1. Ensure thorough testing on testnet.

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully:
```bash
cat deployments/default.mainnet-plan.yaml
```

4. Apply the deployment:
```bash
clarinet deployments apply --mainnet
```

5. Record the deployed contract address for integration purposes.

### Post-Deployment Setup

1. Register initial verifiers:
```clarity
(contract-call? .GlowProof register-verifier
    'SP1VERIFIER...
    "Certification Lab Name"
    "Certification Type"
)
```

2. Communicate the contract address to cosmetic brands for product registration.

## Security Notes

### Access Control

- **Contract Owner**: Only the deploying address can register and deactivate verifiers. This address is set at deployment and cannot be changed.
- **Product Owners**: Only the product owner can add ingredient lists, testing data, claims, and transfer ownership.
- **Verifiers**: Only registered and active verifiers can verify products and claims.

### Data Integrity

- **Hash Storage**: Ingredient and test result hashes are stored as 32-byte buffers, allowing off-chain verification of actual data against on-chain hashes.
- **Immutable Records**: Once created, products and claims cannot be deleted, only updated with additional information or verification status.
- **Block Height Timestamps**: Creation times use `stacks-block-height` for trustless timestamping.

### Best Practices

1. **Secure Admin Keys**: The contract owner address controls verifier registration. Use a multisig wallet or hardware wallet for this address.

2. **Verify Off-Chain Data**: Always hash ingredient lists and test results off-chain and compare with stored hashes to ensure data integrity.

3. **Verifier Vetting**: Carefully vet verifiers before registration. Once registered, they can verify any product.

4. **Monitor Verifier Activity**: Regularly review verifier statistics using `get-verifier` to detect unusual activity.

5. **NFT Certificate Handling**: The product certificate NFT is automatically transferred with product ownership. Ensure proper wallet security.

### Limitations

- **No Update Mechanism**: Products cannot be updated after creation; only additional data can be added.
- **Single Testing Record**: Each product can only have one testing data record; consider extending for multiple tests.
- **No Claim Revocation**: Verified claims cannot be revoked; consider implementing a dispute mechanism if needed.

### Audit Recommendations

Before mainnet deployment:

1. Conduct a thorough code review
2. Perform formal verification of critical functions
3. Test all edge cases and error conditions
4. Consider a professional smart contract audit

## License

This project is licensed under the MIT License - see the LICENSE file for details.

---

For questions, issues, or contributions, please open an issue on the project repository.
