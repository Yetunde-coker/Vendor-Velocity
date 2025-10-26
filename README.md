# VendorVelocity - Invoice Tokenization Platform

A decentralized e-commerce marketplace solution built on the Stacks blockchain that enables vendors to tokenize large order invoices for immediate liquidity.

## Overview

VendorVelocity solves a critical cash flow problem for e-commerce vendors: waiting 30, 60, or 90 days for payment on large orders. By tokenizing invoices, vendors can sell their payment rights to third parties and receive immediate funding, while buyers maintain their normal payment terms.

## Features

- **Invoice Creation**: Vendors can create digital invoices with complete order details
- **Invoice Tokenization**: Convert invoice payment rights into tradeable digital assets
- **Instant Liquidity**: Vendors receive immediate payment by selling tokenized invoices
- **Payment Processing**: Buyers pay directly through the smart contract
- **Secondary Market**: Token holders can trade invoice rights
- **Platform Fees**: Built-in fee mechanism for marketplace sustainability (default 2.5%)

## How It Works

### 1. Vendor Creates Invoice
```clarity
(contract-call? .vendor-velocity create-invoice 
    buyer-principal 
    u1000000 ;; 1000 STX
    u5000 ;; due at block 5000
    "Order #12345 - Electronics")
```

### 2. Vendor Tokenizes Invoice (Optional)
```clarity
(contract-call? .vendor-velocity tokenize-invoice 
    u1 ;; invoice-id
    investor-principal
    u950000) ;; 950 STX (5% discount for early payment)
```

### 3. Buyer Pays Invoice
```clarity
(contract-call? .vendor-velocity pay-invoice u1)
```

## Contract Functions

### Public Functions

#### `create-invoice`
Creates a new invoice on the platform.

**Parameters:**
- `buyer` (principal): The buyer's wallet address
- `amount` (uint): Invoice amount in micro-STX
- `due-date` (uint): Block height when payment is due
- `description` (string-ascii 256): Invoice description

**Returns:** Invoice ID

**Example:**
```clarity
(contract-call? .vendor-velocity create-invoice 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u5000000
    u10000
    "Wholesale order - 100 units")
```

---

#### `tokenize-invoice`
Converts invoice payment rights into a tradeable token.

**Parameters:**
- `invoice-id` (uint): The invoice to tokenize
- `new-holder` (principal): The investor/buyer of the token
- `sale-price` (uint): Amount the investor pays (in micro-STX)

**Returns:** Boolean success

**Notes:**
- Only the original vendor can tokenize their invoice
- Platform fee is automatically deducted
- Invoice cannot be already paid

---

#### `pay-invoice`
Buyer fulfills payment obligation.

**Parameters:**
- `invoice-id` (uint): The invoice to pay

**Returns:** Boolean success

**Notes:**
- Payment goes to current token holder (if tokenized) or original vendor
- Only the buyer can call this function
- Invoice can only be paid once

---

#### `transfer-token`
Current token holder transfers rights to another party.

**Parameters:**
- `invoice-id` (uint): The tokenized invoice
- `new-holder` (principal): New token holder
- `transfer-price` (uint): Sale price (in micro-STX)

**Returns:** Boolean success

---

#### `set-platform-fee`
Admin function to update platform fee percentage.

**Parameters:**
- `new-fee` (uint): Fee in basis points (250 = 2.5%)

**Returns:** Boolean success

**Notes:**
- Only contract owner can call
- Maximum fee is 10% (1000 basis points)

---

### Read-Only Functions

#### `get-invoice`
Retrieves complete invoice details.

**Parameters:**
- `invoice-id` (uint): The invoice to query

**Returns:** Invoice data or none

---

#### `get-vendor-invoices`
Lists all invoices created by a vendor.

**Parameters:**
- `vendor` (principal): Vendor's address

**Returns:** List of invoice IDs

---

#### `get-buyer-invoices`
Lists all invoices for a buyer.

**Parameters:**
- `buyer` (principal): Buyer's address

**Returns:** List of invoice IDs

---

#### `get-platform-fee-percentage`
Returns current platform fee.

**Returns:** Fee in basis points

---

#### `calculate-platform-fee`
Calculates fee for a given amount.

**Parameters:**
- `amount` (uint): The amount to calculate fee on

**Returns:** Fee amount

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Only contract owner can perform this action |
| u101 | `err-not-found` | Invoice not found |
| u102 | `err-unauthorized` | Caller not authorized for this action |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-invalid-amount` | Amount must be greater than zero |
| u105 | `err-invoice-paid` | Invoice already paid |
| u106 | `err-insufficient-funds` | Insufficient funds for transaction |
| u107 | `err-invoice-expired` | Due date must be in the future |

## Use Cases

### 1. Working Capital Management
E-commerce vendors with 60-day payment terms can tokenize invoices to receive 90-95% of invoice value immediately, improving cash flow.

### 2. Invoice Factoring
Financial institutions can purchase tokenized invoices as investments, earning the spread between purchase price and face value.

### 3. Supply Chain Finance
Suppliers can maintain operations by converting outstanding invoices into immediate capital without taking on debt.

### 4. Marketplace Liquidity
Create a secondary market where invoice tokens can be traded, providing price discovery and liquidity.

## Security Features

- **Authorization Checks**: Only authorized parties can perform specific actions
- **Double-Payment Prevention**: Invoices can only be paid once
- **Amount Validation**: All amounts must be positive
- **Date Validation**: Due dates must be in the future
- **Fee Caps**: Platform fees limited to maximum 10%
- **Immutable Records**: Invoice history preserved on blockchain

## Installation & Testing

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for deployment

### Setup
```bash
# Clone repository
git clone <repository-url>
cd vendor-velocity

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

### Running Tests
```bash
npm install
npm test
```

## Economics

### Platform Fee Structure
- Default: 2.5% of tokenization sale price
- Adjustable by contract owner
- Maximum: 10%
- Paid by investor/token purchaser

### Example Transaction
```
Invoice Amount: 1000 STX
Tokenization Sale Price: 950 STX (5% discount)
Platform Fee: 23.75 STX (2.5% of 950)
Vendor Receives: 926.25 STX
Investor Profit at Maturity: 50 STX (5.26% return)
```

## Deployment

### Testnet
```bash
clarinet deploy --testnet
```

### Mainnet
```bash
clarinet deploy --mainnet
```

## Roadmap

- [ ] Multi-signature approval for large invoices
- [ ] Partial invoice payments
- [ ] Integration with major e-commerce platforms
- [ ] Automated credit scoring for vendors
- [ ] NFT representation of tokenized invoices
- [ ] DAO governance for platform parameters

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.

## License

MIT License - See LICENSE file for details

## Support

For questions or support:
- GitHub Issues: [Create an issue]
- Documentation: [Link to docs]
- Community: [Discord/Telegram link]

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits before deploying to mainnet. The developers assume no liability for financial losses incurred through use of this contract.

