(define-constant err-not-member (err u101))
(define-constant err-invalid-proposal (err u108))
(define-constant err-already-voted (err u109))
(define-constant err-voting-ended (err u110))
(define-constant err-voting-active (err u111))
(define-constant err-proposal-failed (err u112))

(define-data-var proposal-counter uint u0)
(define-data-var voting-period uint u1000)

(define-map proposals uint {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    created-at: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    passed: bool
})

(define-map member-votes { proposal-id: uint, member: principal } {
    vote: bool,
    voting-power: uint
})

(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (proposal-id (+ (var-get proposal-counter) u1))
        (current-block stacks-block-height)
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (> (len title) u0) err-invalid-proposal)
    
    (map-set proposals proposal-id {
        title: title,
        description: description,
        proposer: caller,
        created-at: current-block,
        end-block: (+ current-block (var-get voting-period)),
        votes-for: u0,
        votes-against: u0,
        executed: false,
        passed: false
    })
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
    )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (proposal-data (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
        (vote-key { proposal-id: proposal-id, member: caller })
        (voting-power (get stake member-data))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (< stacks-block-height (get end-block proposal-data)) err-voting-ended)
    (asserts! (is-none (map-get? member-votes vote-key)) err-already-voted)
    
    (map-set member-votes vote-key {
        vote: vote-for,
        voting-power: voting-power
    })
    
    (map-set proposals proposal-id 
        (if vote-for
            (merge proposal-data { votes-for: (+ (get votes-for proposal-data) voting-power) })
            (merge proposal-data { votes-against: (+ (get votes-against proposal-data) voting-power) })
        )
    )
    
    (ok true)
    )
)

(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal-data (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
        (votes-for (get votes-for proposal-data))
        (votes-against (get votes-against proposal-data))
        (passed (> votes-for votes-against))
    )
    (asserts! (>= stacks-block-height (get end-block proposal-data)) err-voting-active)
    (asserts! (not (get executed proposal-data)) err-proposal-failed)
    
    (map-set proposals proposal-id (merge proposal-data {
        executed: true,
        passed: passed
    }))
    
    (ok passed)
    )
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-member-vote (proposal-id uint) (member principal))
    (map-get? member-votes { proposal-id: proposal-id, member: member })
)

(define-read-only (get-voting-stats)
    {
        total-proposals: (var-get proposal-counter),
        voting-period: (var-get voting-period)
    }
)
