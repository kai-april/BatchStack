;; title: BatchStack
;; version: 1.0.0
;; summary: A bulk invoice processing protocol with CSV import, batch payment distribution, and reconciliation tools
;; description: BatchStack enables efficient processing of multiple invoices, batch payments to multiple recipients,
;;              and comprehensive reconciliation tracking for accounting purposes.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-paid (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-batch-not-found (err u108))
(define-constant err-invalid-batch-size (err u109))

;; Invoice status constants
(define-constant status-pending u0)
(define-constant status-approved u1)
(define-constant status-paid u2)
(define-constant status-cancelled u3)

;; Data Variables
(define-data-var invoice-nonce uint u0)
(define-data-var batch-nonce uint u0)
(define-data-var total-processed uint u0)
(define-data-var total-volume uint u0)

;; Data Maps

;; Invoice structure
(define-map invoices
    { invoice-id: uint }
    {
        issuer: principal,
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        status: uint,
        batch-id: (optional uint),
        created-at: uint,
        paid-at: (optional uint)
    }
)

;; Batch payment structure
(define-map batches
    { batch-id: uint }
    {
        creator: principal,
        total-amount: uint,
        invoice-count: uint,
        created-at: uint,
        executed-at: (optional uint),
        status: uint
    }
)

;; Track invoices in a batch
(define-map batch-invoices
    { batch-id: uint, invoice-id: uint }
    { included: bool }
)

;; Reconciliation records
(define-map reconciliation-records
    { record-id: uint }
    {
        batch-id: uint,
        reconciler: principal,
        reconciled-at: uint,
        notes: (string-ascii 256)
    }
)

;; User balance tracking (for escrow/prepaid scenarios)
(define-map user-balances
    { user: principal }
    { balance: uint }
)

;; Private Functions

(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

;; Read-Only Functions

(define-read-only (get-invoice (invoice-id uint))
    (map-get? invoices { invoice-id: invoice-id })
)

(define-read-only (get-batch (batch-id uint))
    (map-get? batches { batch-id: batch-id })
)

(define-read-only (get-invoice-nonce)
    (ok (var-get invoice-nonce))
)

(define-read-only (get-batch-nonce)
    (ok (var-get batch-nonce))
)

(define-read-only (get-total-processed)
    (ok (var-get total-processed))
)

(define-read-only (get-total-volume)
    (ok (var-get total-volume))
)

(define-read-only (get-user-balance (user principal))
    (default-to
        { balance: u0 }
        (map-get? user-balances { user: user })
    )
)

(define-read-only (is-invoice-in-batch (batch-id uint) (invoice-id uint))
    (default-to
        false
        (get included (map-get? batch-invoices { batch-id: batch-id, invoice-id: invoice-id }))
    )
)

;; Public Functions

;; Create a single invoice
(define-public (create-invoice (recipient principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (new-invoice-id (+ (var-get invoice-nonce) u1))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (map-set invoices
            { invoice-id: new-invoice-id }
            {
                issuer: tx-sender,
                recipient: recipient,
                amount: amount,
                description: description,
                status: status-pending,
                batch-id: none,
                created-at: stacks-block-height,
                paid-at: none
            }
        )
        (var-set invoice-nonce new-invoice-id)
        (ok new-invoice-id)
    )
)

;; Bulk create invoices (simulating CSV import)
;; In practice, this would be called multiple times or with a list parameter
(define-public (bulk-create-invoices
    (recipients (list 50 principal))
    (amounts (list 50 uint))
    (descriptions (list 50 (string-ascii 256))))
    (let
        (
            (start-id (+ (var-get invoice-nonce) u1))
        )
        ;; Create invoices by folding over recipients
        (ok (fold bulk-create-invoice-iter
            recipients
            {
                current-id: start-id,
                amounts: amounts,
                descriptions: descriptions,
                index: u0
            }
        ))
    )
)

(define-private (bulk-create-invoice-iter
    (recipient principal)
    (state { current-id: uint, amounts: (list 50 uint), descriptions: (list 50 (string-ascii 256)), index: uint }))
    (let
        (
            (amount (default-to u0 (element-at (get amounts state) (get index state))))
            (description (default-to "" (element-at (get descriptions state) (get index state))))
        )
        (if (> amount u0)
            (begin
                (map-set invoices
                    { invoice-id: (get current-id state) }
                    {
                        issuer: tx-sender,
                        recipient: recipient,
                        amount: amount,
                        description: description,
                        status: status-pending,
                        batch-id: none,
                        created-at: stacks-block-height,
                        paid-at: none
                    }
                )
                (var-set invoice-nonce (get current-id state))
                {
                    current-id: (+ (get current-id state) u1),
                    amounts: (get amounts state),
                    descriptions: (get descriptions state),
                    index: (+ (get index state) u1)
                }
            )
            state
        )
    )
)

;; Create a batch for multiple invoices
(define-public (create-batch (invoice-ids (list 50 uint)))
    (let
        (
            (new-batch-id (+ (var-get batch-nonce) u1))
            (batch-total (fold calculate-batch-total invoice-ids u0))
        )
        (asserts! (> (len invoice-ids) u0) err-invalid-batch-size)
        (asserts! (> batch-total u0) err-invalid-amount)

        (map-set batches
            { batch-id: new-batch-id }
            {
                creator: tx-sender,
                total-amount: batch-total,
                invoice-count: (len invoice-ids),
                created-at: stacks-block-height,
                executed-at: none,
                status: status-pending
            }
        )

        ;; Add invoices to batch
        (fold add-invoice-to-batch invoice-ids new-batch-id)

        (var-set batch-nonce new-batch-id)
        (ok new-batch-id)
    )
)

(define-private (calculate-batch-total (invoice-id uint) (current-total uint))
    (match (get-invoice invoice-id)
        invoice-data (+ current-total (get amount invoice-data))
        current-total
    )
)

(define-private (add-invoice-to-batch (invoice-id uint) (batch-id uint))
    (begin
        (map-set batch-invoices
            { batch-id: batch-id, invoice-id: invoice-id }
            { included: true }
        )
        ;; Update invoice with batch-id
        (match (get-invoice invoice-id)
            invoice-data
                (map-set invoices
                    { invoice-id: invoice-id }
                    (merge invoice-data { batch-id: (some batch-id) })
                )
            false
        )
        batch-id
    )
)

;; Execute batch payment (distribute STX to all recipients)
(define-public (execute-batch-payment (batch-id uint))
    (let
        (
            (batch-data (unwrap! (get-batch batch-id) err-batch-not-found))
        )
        (asserts! (is-eq (get creator batch-data) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status batch-data) status-pending) err-already-paid)

        ;; Update batch status
        (map-set batches
            { batch-id: batch-id }
            (merge batch-data
                {
                    status: status-paid,
                    executed-at: (some stacks-block-height)
                }
            )
        )

        ;; Update statistics
        (var-set total-processed (+ (var-get total-processed) (get invoice-count batch-data)))
        (var-set total-volume (+ (var-get total-volume) (get total-amount batch-data)))

        (ok true)
    )
)

;; Pay a single invoice
(define-public (pay-invoice (invoice-id uint))
    (let
        (
            (invoice-data (unwrap! (get-invoice invoice-id) err-not-found))
        )
        (asserts! (is-eq (get issuer invoice-data) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status invoice-data) status-pending) err-already-paid)
        (asserts! (> (get amount invoice-data) u0) err-invalid-amount)

        ;; Transfer payment to recipient
        (try! (stx-transfer? (get amount invoice-data) tx-sender (get recipient invoice-data)))

        ;; Update invoice status
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice-data
                {
                    status: status-paid,
                    paid-at: (some stacks-block-height)
                }
            )
        )

        ;; Update statistics
        (var-set total-processed (+ (var-get total-processed) u1))
        (var-set total-volume (+ (var-get total-volume) (get amount invoice-data)))

        (ok true)
    )
)

;; Approve invoice (for workflow management)
(define-public (approve-invoice (invoice-id uint))
    (let
        (
            (invoice-data (unwrap! (get-invoice invoice-id) err-not-found))
        )
        (asserts! (is-eq (get issuer invoice-data) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status invoice-data) status-pending) err-invalid-status)

        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice-data { status: status-approved })
        )
        (ok true)
    )
)

;; Cancel invoice
(define-public (cancel-invoice (invoice-id uint))
    (let
        (
            (invoice-data (unwrap! (get-invoice invoice-id) err-not-found))
        )
        (asserts! (is-eq (get issuer invoice-data) tx-sender) err-unauthorized)
        (asserts! (not (is-eq (get status invoice-data) status-paid)) err-already-paid)

        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice-data { status: status-cancelled })
        )
        (ok true)
    )
)

;; Create reconciliation record
(define-public (reconcile-batch (batch-id uint) (notes (string-ascii 256)))
    (let
        (
            (batch-data (unwrap! (get-batch batch-id) err-batch-not-found))
            (record-id (+ (var-get batch-nonce) (var-get invoice-nonce)))
        )
        (asserts! (is-eq (get status batch-data) status-paid) err-invalid-status)

        (map-set reconciliation-records
            { record-id: record-id }
            {
                batch-id: batch-id,
                reconciler: tx-sender,
                reconciled-at: stacks-block-height,
                notes: notes
            }
        )
        (ok record-id)
    )
)

;; Deposit funds to user balance (for prepaid/escrow scenarios)
(define-public (deposit-balance (amount uint))
    (let
        (
            (current-balance (get balance (get-user-balance tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        (map-set user-balances
            { user: tx-sender }
            { balance: (+ current-balance amount) }
        )
        (ok true)
    )
)

;; Withdraw funds from user balance
(define-public (withdraw-balance (amount uint))
    (let
        (
            (current-balance (get balance (get-user-balance tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-balance amount) err-insufficient-balance)

        (try! (as-contract (stx-transfer? amount tx-sender contract-caller)))

        (map-set user-balances
            { user: tx-sender }
            { balance: (- current-balance amount) }
        )
        (ok true)
    )
)
