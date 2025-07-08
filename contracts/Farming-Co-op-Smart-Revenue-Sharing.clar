(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-no-stake (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-no-revenue (err u106))
(define-constant err-already-distributed (err u107))

(define-data-var total-members uint u0)
(define-data-var total-stake uint u0)
(define-data-var current-harvest-id uint u0)
(define-data-var contract-balance uint u0)

(define-map members principal {
    stake: uint,
    joined-at: uint,
    total-earned: uint,
    is-active: bool
})

(define-map harvests uint {
    total-revenue: uint,
    distributed: bool,
    harvest-date: uint,
    members-count: uint
})

(define-map member-harvest-claims { member: principal, harvest-id: uint } {
    amount: uint,
    claimed: bool
})

(define-public (join-coop (initial-stake uint))
    (let (
        (caller tx-sender)
        (current-block stacks-block-height)
    )
    (asserts! (> initial-stake u0) err-invalid-amount)
    (asserts! (is-none (map-get? members caller)) err-already-member)
    (asserts! (>= (stx-get-balance caller) initial-stake) err-insufficient-funds)
    
    (try! (stx-transfer? initial-stake caller (as-contract tx-sender)))
    
    (map-set members caller {
        stake: initial-stake,
        joined-at: current-block,
        total-earned: u0,
        is-active: true
    })
    
    (var-set total-members (+ (var-get total-members) u1))
    (var-set total-stake (+ (var-get total-stake) initial-stake))
    (var-set contract-balance (+ (var-get contract-balance) initial-stake))
    
    (ok true)
    )
)

(define-public (increase-stake (additional-stake uint))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (map-get? members caller) err-not-member))
    )
    (asserts! (> additional-stake u0) err-invalid-amount)
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (>= (stx-get-balance caller) additional-stake) err-insufficient-funds)
    
    (try! (stx-transfer? additional-stake caller (as-contract tx-sender)))
    
    (map-set members caller (merge member-data {
        stake: (+ (get stake member-data) additional-stake)
    }))
    
    (var-set total-stake (+ (var-get total-stake) additional-stake))
    (var-set contract-balance (+ (var-get contract-balance) additional-stake))
    
    (ok true)
    )
)

(define-public (add-harvest-revenue (revenue uint))
    (let (
        (harvest-id (+ (var-get current-harvest-id) u1))
        (current-block stacks-block-height)
        (members-count (var-get total-members))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> revenue u0) err-invalid-amount)
    (asserts! (> members-count u0) err-not-member)
    
    (try! (stx-transfer? revenue tx-sender (as-contract tx-sender)))
    
    (map-set harvests harvest-id {
        total-revenue: revenue,
        distributed: false,
        harvest-date: current-block,
        members-count: members-count
    })
    
    (var-set current-harvest-id harvest-id)
    (var-set contract-balance (+ (var-get contract-balance) revenue))
    
    (ok harvest-id)
    )
)
(define-public (distribute-harvest (harvest-id uint))
    (let (
        (harvest-data (unwrap! (map-get? harvests harvest-id) err-no-revenue))
        (total-revenue (get total-revenue harvest-data))
        (current-total-stake (var-get total-stake))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get distributed harvest-data)) err-already-distributed)
    (asserts! (> current-total-stake u0) err-no-stake)
    
    (map-set harvests harvest-id (merge harvest-data {
        distributed: true
    }))
    
    (ok true)
    )
)

(define-public (claim-harvest-share (harvest-id uint))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (map-get? members caller) err-not-member))
        (harvest-data (unwrap! (map-get? harvests harvest-id) err-no-revenue))
        (claim-key { member: caller, harvest-id: harvest-id })
        (existing-claim (map-get? member-harvest-claims claim-key))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (get distributed harvest-data) err-no-revenue)
    (asserts! (is-none existing-claim) err-already-distributed)
    
    (let (
        (member-stake (get stake member-data))
        (total-revenue (get total-revenue harvest-data))
        (current-total-stake (var-get total-stake))
        (member-share (/ (* total-revenue member-stake) current-total-stake))
    )
    (asserts! (> member-share u0) err-invalid-amount)
    (asserts! (>= (var-get contract-balance) member-share) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? member-share tx-sender caller)))
    
    (map-set member-harvest-claims claim-key {
        amount: member-share,
        claimed: true
    })
    
    (map-set members caller (merge member-data {
        total-earned: (+ (get total-earned member-data) member-share)
    }))
    
    (var-set contract-balance (- (var-get contract-balance) member-share))
    
    (ok member-share)
    )
    )
)

(define-public (leave-coop)
    (let (
        (caller tx-sender)
        (member-data (unwrap! (map-get? members caller) err-not-member))
        (member-stake (get stake member-data))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (> member-stake u0) err-no-stake)
    (asserts! (>= (var-get contract-balance) member-stake) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? member-stake tx-sender caller)))
    
    (map-set members caller (merge member-data {
        stake: u0,
        is-active: false
    }))
    
    (var-set total-members (- (var-get total-members) u1))
    (var-set total-stake (- (var-get total-stake) member-stake))
    (var-set contract-balance (- (var-get contract-balance) member-stake))
    
    (ok member-stake)
    )
)

(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

(define-read-only (get-harvest-info (harvest-id uint))
    (map-get? harvests harvest-id)
)

(define-read-only (get-member-claim (member principal) (harvest-id uint))
    (map-get? member-harvest-claims { member: member, harvest-id: harvest-id })
)

(define-read-only (get-coop-stats)
    {
        total-members: (var-get total-members),
        total-stake: (var-get total-stake),
        current-harvest-id: (var-get current-harvest-id),
        contract-balance: (var-get contract-balance)
    }
)

(define-read-only (calculate-member-share (member principal) (harvest-id uint))
    (let (
        (member-data (map-get? members member))
        (harvest-data (map-get? harvests harvest-id))
    )
    (match member-data member-info
        (match harvest-data harvest-info
            (let (
                (member-stake (get stake member-info))
                (total-revenue (get total-revenue harvest-info))
                (current-total-stake (var-get total-stake))
            )
            (if (> current-total-stake u0)
                (some (/ (* total-revenue member-stake) current-total-stake))
                none
            )
            )
            none
        )
        none
    )
    )
)

(define-read-only (get-contract-owner)
    contract-owner
)
