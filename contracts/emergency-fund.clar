(define-constant err-not-member (err u101))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-amount (err u105))
(define-constant err-emergency-active (err u113))
(define-constant err-no-emergency (err u114))
(define-constant err-already-voted-emergency (err u115))
(define-constant err-insufficient-votes (err u116))

(define-data-var fund-balance uint u0)
(define-data-var emergency-counter uint u0)
(define-data-var min-approval-percentage uint u60)

(define-map member-contributions principal uint)
(define-map emergencies uint {
    requestor: principal,
    amount: uint,
    reason: (string-ascii 200),
    votes-for: uint,
    votes-against: uint,
    total-voting-power: uint,
    created-at: uint,
    resolved: bool,
    approved: bool
})
(define-map emergency-votes { emergency-id: uint, member: principal } bool)

(define-public (contribute-to-fund (amount uint))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (current-contribution (default-to u0 (map-get? member-contributions caller)))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (stx-get-balance caller) amount) err-insufficient-funds)
    
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    (map-set member-contributions caller (+ current-contribution amount))
    (var-set fund-balance (+ (var-get fund-balance) amount))
    
    (ok true)
    )
)

(define-public (request-emergency-aid (amount uint) (reason (string-ascii 200)))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (emergency-id (+ (var-get emergency-counter) u1))
        (coop-stats (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-coop-stats))
        (total-voting-power (get total-stake coop-stats))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (var-get fund-balance)) err-insufficient-funds)
    (asserts! (> (len reason) u0) err-invalid-amount)
    
    (map-set emergencies emergency-id {
        requestor: caller,
        amount: amount,
        reason: reason,
        votes-for: u0,
        votes-against: u0,
        total-voting-power: total-voting-power,
        created-at: stacks-block-height,
        resolved: false,
        approved: false
    })
    
    (var-set emergency-counter emergency-id)
    (ok emergency-id)
    )
)

(define-public (vote-on-emergency (emergency-id uint) (approve bool))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (emergency-data (unwrap! (map-get? emergencies emergency-id) err-no-emergency))
        (vote-key { emergency-id: emergency-id, member: caller })
        (voting-power (get stake member-data))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (not (get resolved emergency-data)) err-emergency-active)
    (asserts! (is-none (map-get? emergency-votes vote-key)) err-already-voted-emergency)
    
    (map-set emergency-votes vote-key approve)
    
    (map-set emergencies emergency-id 
        (if approve
            (merge emergency-data { votes-for: (+ (get votes-for emergency-data) voting-power) })
            (merge emergency-data { votes-against: (+ (get votes-against emergency-data) voting-power) })
        )
    )
    
    (ok true)
    )
)

(define-public (execute-emergency-withdrawal (emergency-id uint))
    (let (
        (emergency-data (unwrap! (map-get? emergencies emergency-id) err-no-emergency))
        (votes-for (get votes-for emergency-data))
        (total-voting-power (get total-voting-power emergency-data))
        (approval-threshold (/ (* total-voting-power (var-get min-approval-percentage)) u100))
        (approved (>= votes-for approval-threshold))
    )
    (asserts! (not (get resolved emergency-data)) err-emergency-active)
    (asserts! approved err-insufficient-votes)
    
    (let (
        (amount (get amount emergency-data))
        (requestor (get requestor emergency-data))
    )
    (try! (as-contract (stx-transfer? amount tx-sender requestor)))
    
    (map-set emergencies emergency-id (merge emergency-data {
        resolved: true,
        approved: true
    }))
    
    (var-set fund-balance (- (var-get fund-balance) amount))
    (ok amount)
    )
    )
)

(define-read-only (get-fund-balance)
    (var-get fund-balance)
)

(define-read-only (get-member-contribution (member principal))
    (default-to u0 (map-get? member-contributions member))
)

(define-read-only (get-emergency-details (emergency-id uint))
    (map-get? emergencies emergency-id)
)

(define-read-only (get-emergency-vote (emergency-id uint) (member principal))
    (map-get? emergency-votes { emergency-id: emergency-id, member: member })
)
