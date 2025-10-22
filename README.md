# BatchStack

A bulk invoice processing protocol built on Stacks blockchain with CSV import capabilities, batch payment distribution, and comprehensive reconciliation tools for streamlined accounting workflows.

## Overview

BatchStack is a Clarity smart contract that enables businesses and organizations to efficiently manage and process multiple invoices simultaneously. The protocol supports creating invoices individually or in bulk, organizing them into batches for consolidated payment processing, and maintaining detailed reconciliation records for accounting purposes.

## Features

- **Individual Invoice Creation**: Create single invoices with recipient, amount, and description
- **Bulk Invoice Processing**: Import and create up to 50 invoices at once (simulating CSV import)
- **Batch Payment Management**: Group multiple invoices into batches for consolidated processing
- **Automated Payment Distribution**: Execute batch payments to distribute STX to multiple recipients
- **Invoice Workflow**: Support for invoice states (pending, approved, paid, cancelled)
- **Reconciliation Tracking**: Create and maintain reconciliation records for completed batches
- **Balance Management**: Deposit and withdraw funds for prepaid/escrow scenarios
- **Statistical Tracking**: Monitor total processed invoices and payment volume
- **Authorization Controls**: Owner and issuer-based permissions for secure operations

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Limits
- **Maximum Batch Size**: 50 invoices per batch
- **Description Length**: 256 ASCII characters
- **Notes Length**: 256 ASCII characters (reconciliation)

### Invoice Status Codes
- `0` - Pending: Invoice created, awaiting approval or payment
- `1` - Approved: Invoice approved, ready for payment
- `2` - Paid: Invoice successfully paid
- `3` - Cancelled: Invoice cancelled by issuer

### Error Codes
- `u100` - Owner-only operation
- `u101` - Invoice/batch not found
- `u102` - Resource already exists
- `u103` - Invalid amount (must be greater than 0)
- `u104` - Insufficient balance
- `u105` - Invoice/batch already paid
- `u106` - Invalid status for operation
- `u107` - Unauthorized access
- `u108` - Batch not found
- `u109` - Invalid batch size

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- Node.js v18 or higher
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BatchStack
```

2. Install dependencies:
```bash
cd BatchStack_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Single Invoice

```clarity
(contract-call? .BatchStack create-invoice
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
    u1000000                                       ;; amount in microSTX
    "Consulting services - January 2024")          ;; description
```

### Bulk Creating Invoices

```clarity
(contract-call? .BatchStack bulk-create-invoices
    (list 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
          'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE)  ;; recipients
    (list u1000000 u2000000)                          ;; amounts
    (list "Invoice 1" "Invoice 2"))                   ;; descriptions
```

### Creating a Batch

```clarity
(contract-call? .BatchStack create-batch
    (list u1 u2 u3 u4 u5))  ;; invoice IDs to include in batch
```

### Executing Batch Payment

```clarity
(contract-call? .BatchStack execute-batch-payment u1)  ;; batch ID
```

### Paying Individual Invoice

```clarity
(contract-call? .BatchStack pay-invoice u1)  ;; invoice ID
```

### Approving an Invoice

```clarity
(contract-call? .BatchStack approve-invoice u1)  ;; invoice ID
```

### Cancelling an Invoice

```clarity
(contract-call? .BatchStack cancel-invoice u1)  ;; invoice ID
```

### Creating Reconciliation Record

```clarity
(contract-call? .BatchStack reconcile-batch
    u1                                           ;; batch ID
    "Reconciled with QuickBooks export Q1-2024") ;; notes
```

### Managing Balance (Escrow)

Deposit funds:
```clarity
(contract-call? .BatchStack deposit-balance u10000000)  ;; amount in microSTX
```

Withdraw funds:
```clarity
(contract-call? .BatchStack withdraw-balance u5000000)  ;; amount in microSTX
```

## Contract Functions Documentation

### Read-Only Functions

#### get-invoice
```clarity
(define-read-only (get-invoice (invoice-id uint)))
```
Retrieves invoice details by ID.

**Parameters:**
- `invoice-id`: Unique identifier for the invoice

**Returns:** Optional invoice data structure

#### get-batch
```clarity
(define-read-only (get-batch (batch-id uint)))
```
Retrieves batch details by ID.

**Parameters:**
- `batch-id`: Unique identifier for the batch

**Returns:** Optional batch data structure

#### get-invoice-nonce
```clarity
(define-read-only (get-invoice-nonce))
```
Returns the current invoice counter.

**Returns:** Current invoice nonce value

#### get-batch-nonce
```clarity
(define-read-only (get-batch-nonce))
```
Returns the current batch counter.

**Returns:** Current batch nonce value

#### get-total-processed
```clarity
(define-read-only (get-total-processed))
```
Returns the total number of invoices processed.

**Returns:** Total count of processed invoices

#### get-total-volume
```clarity
(define-read-only (get-total-volume))
```
Returns the total payment volume in microSTX.

**Returns:** Cumulative payment volume

#### get-user-balance
```clarity
(define-read-only (get-user-balance (user principal)))
```
Returns the balance for a specific user in the escrow system.

**Parameters:**
- `user`: Principal address of the user

**Returns:** Balance structure with amount

#### is-invoice-in-batch
```clarity
(define-read-only (is-invoice-in-batch (batch-id uint) (invoice-id uint)))
```
Checks if an invoice is included in a specific batch.

**Parameters:**
- `batch-id`: Batch identifier
- `invoice-id`: Invoice identifier

**Returns:** Boolean indicating membership

### Public Functions

#### create-invoice
```clarity
(define-public (create-invoice (recipient principal) (amount uint) (description (string-ascii 256))))
```
Creates a new invoice.

**Parameters:**
- `recipient`: Payment recipient address
- `amount`: Invoice amount in microSTX
- `description`: Invoice description (max 256 chars)

**Returns:** New invoice ID on success

**Errors:**
- `err-invalid-amount`: Amount must be greater than 0

#### bulk-create-invoices
```clarity
(define-public (bulk-create-invoices
    (recipients (list 50 principal))
    (amounts (list 50 uint))
    (descriptions (list 50 (string-ascii 256)))))
```
Creates multiple invoices in a single transaction.

**Parameters:**
- `recipients`: List of recipient addresses (max 50)
- `amounts`: List of invoice amounts (max 50)
- `descriptions`: List of descriptions (max 50)

**Returns:** Processing state on success

#### create-batch
```clarity
(define-public (create-batch (invoice-ids (list 50 uint))))
```
Groups multiple invoices into a batch for consolidated payment.

**Parameters:**
- `invoice-ids`: List of invoice IDs (max 50)

**Returns:** New batch ID on success

**Errors:**
- `err-invalid-batch-size`: Batch must contain at least one invoice
- `err-invalid-amount`: Batch total must be greater than 0

#### execute-batch-payment
```clarity
(define-public (execute-batch-payment (batch-id uint)))
```
Executes payment for all invoices in a batch.

**Parameters:**
- `batch-id`: Batch identifier

**Returns:** Boolean true on success

**Errors:**
- `err-batch-not-found`: Batch does not exist
- `err-unauthorized`: Only batch creator can execute
- `err-already-paid`: Batch already processed

#### pay-invoice
```clarity
(define-public (pay-invoice (invoice-id uint)))
```
Pays a single invoice, transferring STX to the recipient.

**Parameters:**
- `invoice-id`: Invoice identifier

**Returns:** Boolean true on success

**Errors:**
- `err-not-found`: Invoice does not exist
- `err-unauthorized`: Only invoice issuer can pay
- `err-already-paid`: Invoice already paid
- `err-invalid-amount`: Invalid payment amount

#### approve-invoice
```clarity
(define-public (approve-invoice (invoice-id uint)))
```
Changes invoice status to approved.

**Parameters:**
- `invoice-id`: Invoice identifier

**Returns:** Boolean true on success

**Errors:**
- `err-not-found`: Invoice does not exist
- `err-unauthorized`: Only invoice issuer can approve
- `err-invalid-status`: Invoice must be in pending status

#### cancel-invoice
```clarity
(define-public (cancel-invoice (invoice-id uint)))
```
Cancels an unpaid invoice.

**Parameters:**
- `invoice-id`: Invoice identifier

**Returns:** Boolean true on success

**Errors:**
- `err-not-found`: Invoice does not exist
- `err-unauthorized`: Only invoice issuer can cancel
- `err-already-paid`: Cannot cancel paid invoice

#### reconcile-batch
```clarity
(define-public (reconcile-batch (batch-id uint) (notes (string-ascii 256))))
```
Creates a reconciliation record for a paid batch.

**Parameters:**
- `batch-id`: Batch identifier
- `notes`: Reconciliation notes (max 256 chars)

**Returns:** New reconciliation record ID

**Errors:**
- `err-batch-not-found`: Batch does not exist
- `err-invalid-status`: Batch must be paid to reconcile

#### deposit-balance
```clarity
(define-public (deposit-balance (amount uint)))
```
Deposits STX into the contract for escrow/prepaid scenarios.

**Parameters:**
- `amount`: Amount to deposit in microSTX

**Returns:** Boolean true on success

**Errors:**
- `err-invalid-amount`: Amount must be greater than 0

#### withdraw-balance
```clarity
(define-public (withdraw-balance (amount uint)))
```
Withdraws STX from user's contract balance.

**Parameters:**
- `amount`: Amount to withdraw in microSTX

**Returns:** Boolean true on success

**Errors:**
- `err-invalid-amount`: Amount must be greater than 0
- `err-insufficient-balance`: Insufficient balance for withdrawal

## Deployment Guide

### Local Deployment (Clarinet Console)

1. Start Clarinet console:
```bash
cd BatchStack_contract
clarinet console
```

2. Deploy the contract (automatically deployed in console mode):
```clarity
;; Contract is pre-deployed, you can immediately interact with it
(contract-call? .BatchStack get-invoice-nonce)
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[network.testnet]
stacks_node_rpc_address = "https://api.testnet.hiro.so"
deployment_fee_rate = 10
```

2. Check the deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review the contract thoroughly and ensure all tests pass:
```bash
npm run test:report
```

2. Configure mainnet deployment in `Clarinet.toml`:
```toml
[network.mainnet]
stacks_node_rpc_address = "https://api.hiro.so"
deployment_fee_rate = 10
```

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Data Structures

### Invoice
```clarity
{
    issuer: principal,           ;; Invoice creator
    recipient: principal,        ;; Payment recipient
    amount: uint,               ;; Amount in microSTX
    description: (string-ascii 256),  ;; Invoice description
    status: uint,               ;; Status code (0-3)
    batch-id: (optional uint),  ;; Associated batch ID
    created-at: uint,           ;; Block height at creation
    paid-at: (optional uint)    ;; Block height when paid
}
```

### Batch
```clarity
{
    creator: principal,          ;; Batch creator
    total-amount: uint,         ;; Sum of all invoice amounts
    invoice-count: uint,        ;; Number of invoices in batch
    created-at: uint,           ;; Block height at creation
    executed-at: (optional uint), ;; Block height when executed
    status: uint                ;; Status code (0-3)
}
```

### Reconciliation Record
```clarity
{
    batch-id: uint,                    ;; Associated batch
    reconciler: principal,             ;; Who performed reconciliation
    reconciled-at: uint,              ;; Block height of reconciliation
    notes: (string-ascii 256)         ;; Reconciliation notes
}
```

## Security Notes

### Access Control
- **Invoice Operations**: Only the invoice issuer can approve, cancel, or pay their invoices
- **Batch Operations**: Only the batch creator can execute batch payments
- **Contract Owner**: Defined at deployment, immutable
- **Balance Operations**: Users can only manage their own balances

### Best Practices

1. **Amount Validation**: All amounts must be greater than zero to prevent invalid transactions
2. **Status Checks**: Invoice and batch status is validated before state transitions
3. **STX Transfers**: Payment functions use `stx-transfer?` with proper error handling
4. **Immutable Records**: Once created, invoice and batch records maintain historical integrity
5. **Escrow Safety**: Balance deposits transfer STX to the contract using `as-contract`

### Known Limitations

1. **Batch Payment Execution**: The current implementation updates batch status but does not automatically transfer funds to all recipients. Integration with actual STX transfers for each invoice in the batch should be implemented based on specific business requirements.

2. **CSV Import**: Bulk creation accepts lists as parameters. External CSV parsing must be handled off-chain before calling the contract.

3. **List Limits**: Clarity enforces a maximum list size of 50 elements for recipients, amounts, and descriptions in bulk operations.

4. **No Events**: The contract does not emit events. Consider adding print statements for better off-chain tracking in production.

5. **Reconciliation**: Reconciliation records are created but not enforced. Additional validation logic may be needed for specific accounting requirements.

### Recommended Audits

Before mainnet deployment:
- Complete smart contract security audit
- Penetration testing for authorization controls
- Review of STX transfer logic and edge cases
- Gas optimization analysis
- Integration testing with frontend applications

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Support

For issues and questions, please open an issue in the repository.
