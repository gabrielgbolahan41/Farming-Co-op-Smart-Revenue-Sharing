(define-constant err-not-member (err u101))
(define-constant err-invalid-amount (err u105))
(define-constant err-no-reputation (err u122))
(define-constant err-already-claimed-daily (err u123))
(define-constant err-insufficient-reputation (err u124))

(define-data-var min-reputation-bonus uint u100)
(define-data-var reputation-multiplier uint u2)
(define-data-var daily-participation-reward uint u10)

(define-map member-reputation principal {
    total-score: uint,
    participation-count: uint,
    last-activity: uint,
    reward-tier: uint,
    bonus-earned: uint
})

(define-map daily-participation { member: principal, day: uint } bool)

(define-public (record-participation)
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (current-reputation (default-to { total-score: u0, participation-count: u0, last-activity: u0, reward-tier: u0, bonus-earned: u0 } 
            (map-get? member-reputation caller)))
        (current-day (/ stacks-block-height u144))
        (daily-key { member: caller, day: current-day })
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (is-none (map-get? daily-participation daily-key)) err-already-claimed-daily)
    
    (map-set daily-participation daily-key true)
    
    (let (
        (new-score (+ (get total-score current-reputation) (var-get daily-participation-reward)))
        (new-count (+ (get participation-count current-reputation) u1))
        (new-tier (/ new-score u100))
    )
    (map-set member-reputation caller {
        total-score: new-score,
        participation-count: new-count,
        last-activity: stacks-block-height,
        reward-tier: new-tier,
        bonus-earned: (get bonus-earned current-reputation)
    })
    (ok new-score)
    )
    )
)

(define-public (claim-reputation-bonus (harvest-id uint))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (reputation-data (unwrap! (map-get? member-reputation caller) err-no-reputation))
        (harvest-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-harvest-info harvest-id) err-invalid-amount))
        (member-share (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing calculate-member-share caller harvest-id) err-invalid-amount))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (>= (get total-score reputation-data) (var-get min-reputation-bonus)) err-insufficient-reputation)
    
    (let (
        (bonus-amount (/ (* member-share (var-get reputation-multiplier)) u100))
        (current-bonus (get bonus-earned reputation-data))
    )
    (map-set member-reputation caller (merge reputation-data {
        bonus-earned: (+ current-bonus bonus-amount)
    }))
    (ok bonus-amount)
    )
    )
)

(define-read-only (get-member-reputation (member principal))
    (map-get? member-reputation member)
)

(define-read-only (calculate-voting-multiplier (member principal))
    (match (map-get? member-reputation member)
        reputation-data
        (let ((tier (get reward-tier reputation-data)))
            (some (+ u100 (* tier u5)))
        )
        none
    )
)

(define-read-only (get-reputation-stats)
    {
        min-reputation-bonus: (var-get min-reputation-bonus),
        reputation-multiplier: (var-get reputation-multiplier),
        daily-reward: (var-get daily-participation-reward)
    }
)

