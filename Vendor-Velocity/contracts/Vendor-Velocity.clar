;; VendorVelocity - E-commerce Invoice Tokenization Platform
;; Allows vendors to tokenize large order invoices for early liquidity

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invoice-paid (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-invoice-expired (err u107))

;; Data Variables
(define-data-var invoice-nonce uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (basis points)

;; Data Maps
(define-map invoices
    uint
    {
        vendor: principal,
        buyer: principal,
        amount: uint,
        due-date: uint,
        created-at: uint,
        is-paid: bool,
        is-tokenized: bool,
        token-holder: (optional principal),
        description: (string-ascii 256)
    }
)

(define-map vendor-invoices
    principal
    (list 100 uint)
)

(define-map buyer-invoices
    principal
    (list 100 uint)
)

;; Read-only functions
(define-read-only (get-invoice (invoice-id uint))
    (map-get? invoices invoice-id)
)

(define-read-only (get-vendor-invoices (vendor principal))
    (default-to (list) (map-get? vendor-invoices vendor))
)

(define-read-only (get-buyer-invoices (buyer principal))
    (default-to (list) (map-get? buyer-invoices buyer))
)

(define-read-only (get-platform-fee-percentage)
    (ok (var-get platform-fee-percentage))
)

(define-read-only (calculate-platform-fee (amount uint))
    (ok (/ (* amount (var-get platform-fee-percentage)) u10000))
)

;; Private functions
(define-private (add-to-vendor-list (vendor principal) (invoice-id uint))
    (let
        (
            (current-list (default-to (list) (map-get? vendor-invoices vendor)))
        )
        (map-set vendor-invoices vendor (unwrap-panic (as-max-len? (append current-list invoice-id) u100)))
    )
)

(define-private (add-to-buyer-list (buyer principal) (invoice-id uint))
    (let
        (
            (current-list (default-to (list) (map-get? buyer-invoices buyer)))
        )
        (map-set buyer-invoices buyer (unwrap-panic (as-max-len? (append current-list invoice-id) u100)))
    )
)

;; Public functions

;; Create a new invoice
(define-public (create-invoice (buyer principal) (amount uint) (due-date uint) (description (string-ascii 256)))
    (let
        (
            (invoice-id (+ (var-get invoice-nonce) u1))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (> due-date stacks-block-height) err-invoice-expired)
        
        (map-set invoices invoice-id {
            vendor: tx-sender,
            buyer: buyer,
            amount: amount,
            due-date: due-date,
            created-at: stacks-block-height,
            is-paid: false,
            is-tokenized: false,
            token-holder: none,
            description: description
        })
        
        (add-to-vendor-list tx-sender invoice-id)
        (add-to-buyer-list buyer invoice-id)
        (var-set invoice-nonce invoice-id)
        
        (ok invoice-id)
    )
)

;; Tokenize an invoice (transfer rights to another party)
(define-public (tokenize-invoice (invoice-id uint) (new-holder principal) (sale-price uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (platform-fee (unwrap-panic (calculate-platform-fee sale-price)))
            (vendor-payment (- sale-price platform-fee))
        )
        (asserts! (is-eq tx-sender (get vendor invoice)) err-unauthorized)
        (asserts! (not (get is-paid invoice)) err-invoice-paid)
        (asserts! (> sale-price u0) err-invalid-amount)
        
        ;; Transfer funds from new holder to vendor
        (try! (stx-transfer? vendor-payment new-holder tx-sender))
        
        ;; Transfer platform fee
        (try! (stx-transfer? platform-fee new-holder contract-owner))
        
        ;; Update invoice
        (map-set invoices invoice-id (merge invoice {
            is-tokenized: true,
            token-holder: (some new-holder)
        }))
        
        (ok true)
    )
)

;; Pay an invoice
(define-public (pay-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (recipient (default-to (get vendor invoice) (get token-holder invoice)))
        )
        (asserts! (is-eq tx-sender (get buyer invoice)) err-unauthorized)
        (asserts! (not (get is-paid invoice)) err-invoice-paid)
        
        ;; Transfer payment
        (try! (stx-transfer? (get amount invoice) tx-sender recipient))
        
        ;; Mark as paid
        (map-set invoices invoice-id (merge invoice { is-paid: true }))
        
        (ok true)
    )
)

;; Transfer tokenized invoice to another holder
(define-public (transfer-token (invoice-id uint) (new-holder principal) (transfer-price uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (current-holder (unwrap! (get token-holder invoice) err-unauthorized))
        )
        (asserts! (is-eq tx-sender current-holder) err-unauthorized)
        (asserts! (not (get is-paid invoice)) err-invoice-paid)
        (asserts! (get is-tokenized invoice) err-unauthorized)
        
        ;; Transfer payment from new holder to current holder
        (try! (stx-transfer? transfer-price new-holder tx-sender))
        
        ;; Update token holder
        (map-set invoices invoice-id (merge invoice {
            token-holder: (some new-holder)
        }))
        
        (ok true)
    )
)

;; Admin function to update platform fee
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)