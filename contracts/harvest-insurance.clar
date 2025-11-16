(define-constant err-not-member (err u101))
(define-constant err-invalid-amount (err u105))
(define-constant err-insufficient-pool (err u125))
(define-constant err-claim-exists (err u126))
(define-constant err-premium-paid (err u127))
(define-constant err-harvest-not-failed (err u128))

(define-data-var insurance-pool uint u0)
(define-data-var premium-rate uint u50)
(define-data-var claim-percentage uint u40)
(define-data-var failed-harvest-threshold uint u100)

(define-map harvest-premiums { member: principal, harvest-id: uint } {
    amount: uint,
    paid-at: uint
})

(define-map insurance-claims { member: principal, harvest-id: uint } {
    claim-amount: uint,
    approved: bool,
    paid-out: bool,
    filed-at: uint
})

(define-public (pay-premium (harvest-id uint))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (member-stake (get stake member-data))
        (premium-amount (/ (* member-stake (var-get premium-rate)) u10000))
        (premium-key { member: caller, harvest-id: harvest-id })
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (> premium-amount u0) err-invalid-amount)
    (asserts! (is-none (map-get? harvest-premiums premium-key)) err-premium-paid)
    (asserts! (>= (stx-get-balance caller) premium-amount) err-insufficient-pool)
    
    (try! (stx-transfer? premium-amount caller (as-contract tx-sender)))
    
    (map-set harvest-premiums premium-key {
        amount: premium-amount,
        paid-at: stacks-block-height
    })
    
    (var-set insurance-pool (+ (var-get insurance-pool) premium-amount))
    (ok premium-amount)
    )
)

(define-public (file-claim (harvest-id uint))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (harvest-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-harvest-info harvest-id) err-invalid-amount))
        (premium-data (unwrap! (map-get? harvest-premiums { member: caller, harvest-id: harvest-id }) err-invalid-amount))
        (claim-key { member: caller, harvest-id: harvest-id })
        (harvest-revenue (get total-revenue harvest-data))
        (member-stake (get stake member-data))
        (expected-share (/ (* harvest-revenue member-stake) (unwrap! (get-total-stake-at-harvest harvest-id) err-invalid-amount)))
        (claim-amount (/ (* expected-share (var-get claim-percentage)) u100))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (<= harvest-revenue (var-get failed-harvest-threshold)) err-harvest-not-failed)
    (asserts! (is-none (map-get? insurance-claims claim-key)) err-claim-exists)
    (asserts! (<= claim-amount (var-get insurance-pool)) err-insufficient-pool)
    
    (try! (as-contract (stx-transfer? claim-amount tx-sender caller)))
    
    (map-set insurance-claims claim-key {
        claim-amount: claim-amount,
        approved: true,
        paid-out: true,
        filed-at: stacks-block-height
    })
    
    (var-set insurance-pool (- (var-get insurance-pool) claim-amount))
    (ok claim-amount)
    )
)

(define-read-only (get-total-stake-at-harvest (harvest-id uint))
    (some (get total-stake (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-coop-stats)))
)

(define-read-only (get-pool-balance)
    (var-get insurance-pool)
)

(define-read-only (get-premium-info (member principal) (harvest-id uint))
    (map-get? harvest-premiums { member: member, harvest-id: harvest-id })
)

(define-read-only (get-claim-info (member principal) (harvest-id uint))
    (map-get? insurance-claims { member: member, harvest-id: harvest-id })
)

(define-read-only (get-insurance-config)
    {
        pool-balance: (var-get insurance-pool),
        premium-rate: (var-get premium-rate),
        claim-percentage: (var-get claim-percentage),
        failed-threshold: (var-get failed-harvest-threshold)
    }
)
