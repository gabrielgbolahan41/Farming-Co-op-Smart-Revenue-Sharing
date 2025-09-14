(define-constant err-not-member (err u101))
(define-constant err-invalid-amount (err u105))
(define-constant err-item-not-found (err u117))
(define-constant err-not-seller (err u118))
(define-constant err-item-sold (err u119))
(define-constant err-cannot-buy-own-item (err u120))
(define-constant err-insufficient-balance (err u121))

(define-data-var item-counter uint u0)

(define-map marketplace-items uint {
    seller: principal,
    title: (string-ascii 50),
    description: (string-ascii 200),
    price: uint,
    category: (string-ascii 20),
    available: bool,
    listed-at: uint
})

(define-map item-purchases uint {
    buyer: principal,
    seller: principal,
    price: uint,
    purchased-at: uint
})

(define-public (list-item (title (string-ascii 50)) (description (string-ascii 200)) 
                         (price uint) (category (string-ascii 20)))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (item-id (+ (var-get item-counter) u1))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (> price u0) err-invalid-amount)
    (asserts! (> (len title) u0) err-invalid-amount)
    
    (map-set marketplace-items item-id {
        seller: caller,
        title: title,
        description: description,
        price: price,
        category: category,
        available: true,
        listed-at: stacks-block-height
    })
    
    (var-set item-counter item-id)
    (ok item-id)
    )
)

(define-public (buy-item (item-id uint))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-member-info caller) err-not-member))
        (item-data (unwrap! (map-get? marketplace-items item-id) err-item-not-found))
        (seller (get seller item-data))
        (price (get price item-data))
    )
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (get available item-data) err-item-sold)
    (asserts! (not (is-eq caller seller)) err-cannot-buy-own-item)
    (asserts! (>= (stx-get-balance caller) price) err-insufficient-balance)
    
    (try! (stx-transfer? price caller seller))
    
    (map-set marketplace-items item-id (merge item-data { available: false }))
    (map-set item-purchases item-id {
        buyer: caller,
        seller: seller,
        price: price,
        purchased-at: stacks-block-height
    })
    
    (ok true)
    )
)

(define-public (remove-item (item-id uint))
    (let (
        (caller tx-sender)
        (item-data (unwrap! (map-get? marketplace-items item-id) err-item-not-found))
    )
    (asserts! (is-eq caller (get seller item-data)) err-not-seller)
    (asserts! (get available item-data) err-item-sold)
    
    (map-set marketplace-items item-id (merge item-data { available: false }))
    (ok true)
    )
)

(define-read-only (get-item (item-id uint))
    (map-get? marketplace-items item-id)
)

(define-read-only (get-purchase (item-id uint))
    (map-get? item-purchases item-id)
)

(define-read-only (get-marketplace-stats)
    { total-items: (var-get item-counter) }
)
