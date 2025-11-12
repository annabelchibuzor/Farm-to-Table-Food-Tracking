;; Farm-to-Table Food Tracking Smart Contract
;; Tracks food items from production to consumption with full supply chain visibility

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-stage (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-expired (err u105))
(define-constant err-invalid-data (err u106))

;; Data Variables
(define-data-var product-nonce uint u0)

;; Supply Chain Stages
(define-constant stage-farm u1)
(define-constant stage-processing u2)
(define-constant stage-warehouse u3)
(define-constant stage-distribution u4)
(define-constant stage-retail u5)
(define-constant stage-sold u6)

;; Data Maps
(define-map products
    { product-id: uint }
    {
        name: (string-ascii 50),
        farmer: principal,
        origin: (string-ascii 100),
        harvest-date: uint,
        expiry-date: uint,
        category: (string-ascii 30),
        quantity: uint,
        unit: (string-ascii 10),
        current-stage: uint,
        current-holder: principal,
        is-organic: bool,
        certifications: (string-ascii 200),
        active: bool
    }
)

(define-map supply-chain-log
    { product-id: uint, stage: uint }
    {
        handler: principal,
        timestamp: uint,
        location: (string-ascii 100),
        temperature: (optional int),
        notes: (string-ascii 200),
        verified: bool
    }
)

(define-map authorized-handlers
    { handler: principal }
    {
        name: (string-ascii 50),
        role: (string-ascii 30),
        active: bool,
        registered-at: uint
    }
)

(define-map product-ratings
    { product-id: uint }
    {
        total-ratings: uint,
        sum-ratings: uint,
        average-rating: uint
    }
)

(define-map consumer-purchases
    { consumer: principal, product-id: uint }
    {
        purchase-date: uint,
        quantity: uint,
        rated: bool
    }
)

;; Validation Functions
(define-private (validate-string-not-empty (str (string-ascii 200)))
    (> (len str) u0)
)

(define-private (validate-product-exists (product-id uint))
    (is-some (map-get? products { product-id: product-id }))
)

;; Authorization Functions
(define-public (register-handler (handler principal) (name (string-ascii 50)) (role (string-ascii 30)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (validate-string-not-empty name) err-invalid-data)
        (asserts! (validate-string-not-empty role) err-invalid-data)
        (asserts! (is-none (map-get? authorized-handlers { handler: handler })) err-already-exists)
        (ok (map-set authorized-handlers
            { handler: handler }
            {
                name: name,
                role: role,
                active: true,
                registered-at: block-height
            }
        ))
    )
)

(define-public (deactivate-handler (handler principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? authorized-handlers { handler: handler })
            auth-data (ok (map-set authorized-handlers
                { handler: handler }
                (merge auth-data { active: false })
            ))
            err-not-found
        )
    )
)

(define-read-only (is-authorized (handler principal))
    (match (map-get? authorized-handlers { handler: handler })
        auth-data (get active auth-data)
        false
    )
)

;; Product Management
(define-public (register-product
    (name (string-ascii 50))
    (origin (string-ascii 100))
    (harvest-date uint)
    (expiry-date uint)
    (category (string-ascii 30))
    (quantity uint)
    (unit (string-ascii 10))
    (is-organic bool)
    (certifications (string-ascii 200)))
    (let
        (
            (product-id (+ (var-get product-nonce) u1))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (validate-string-not-empty name) err-invalid-data)
        (asserts! (validate-string-not-empty origin) err-invalid-data)
        (asserts! (validate-string-not-empty category) err-invalid-data)
        (asserts! (validate-string-not-empty unit) err-invalid-data)
        (asserts! (> expiry-date harvest-date) err-invalid-data)
        (asserts! (> quantity u0) err-invalid-data)
        (asserts! (>= harvest-date block-height) err-invalid-data)
        (map-set products
            { product-id: product-id }
            {
                name: name,
                farmer: tx-sender,
                origin: origin,
                harvest-date: harvest-date,
                expiry-date: expiry-date,
                category: category,
                quantity: quantity,
                unit: unit,
                current-stage: stage-farm,
                current-holder: tx-sender,
                is-organic: is-organic,
                certifications: certifications,
                active: true
            }
        )
        (map-set supply-chain-log
            { product-id: product-id, stage: stage-farm }
            {
                handler: tx-sender,
                timestamp: block-height,
                location: origin,
                temperature: none,
                notes: "Product registered at farm",
                verified: true
            }
        )
        (map-set product-ratings
            { product-id: product-id }
            { total-ratings: u0, sum-ratings: u0, average-rating: u0 }
        )
        (var-set product-nonce product-id)
        (ok product-id)
    )
)

(define-public (update-product-stage
    (product-id uint)
    (new-stage uint)
    (location (string-ascii 100))
    (temperature (optional int))
    (notes (string-ascii 200)))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (validate-product-exists product-id) err-not-found)
        (asserts! (validate-string-not-empty location) err-invalid-data)
        (asserts! (validate-string-not-empty notes) err-invalid-data)
        (asserts! (get active product) err-not-found)
        (asserts! (<= block-height (get expiry-date product)) err-expired)
        (asserts! (and (>= new-stage stage-farm) (<= new-stage stage-sold)) err-invalid-stage)
        (asserts! (> new-stage (get current-stage product)) err-invalid-stage)
        (map-set products
            { product-id: product-id }
            (merge product {
                current-stage: new-stage,
                current-holder: tx-sender
            })
        )
        (map-set supply-chain-log
            { product-id: product-id, stage: new-stage }
            {
                handler: tx-sender,
                timestamp: block-height,
                location: location,
                temperature: temperature,
                notes: notes,
                verified: true
            }
        )
        (ok true)
    )
)

(define-public (transfer-product (product-id uint) (new-holder principal))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
        )
        (asserts! (validate-product-exists product-id) err-not-found)
        (asserts! (is-eq tx-sender (get current-holder product)) err-unauthorized)
        (asserts! (is-authorized new-holder) err-unauthorized)
        (asserts! (get active product) err-not-found)
        (ok (map-set products
            { product-id: product-id }
            (merge product { current-holder: new-holder })
        ))
    )
)

(define-public (purchase-product (product-id uint) (qty uint))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
        )
        (asserts! (validate-product-exists product-id) err-not-found)
        (asserts! (> qty u0) err-invalid-data)
        (asserts! (get active product) err-not-found)
        (asserts! (is-eq (get current-stage product) stage-retail) err-invalid-stage)
        (asserts! (<= block-height (get expiry-date product)) err-expired)
        (asserts! (>= (get quantity product) qty) err-invalid-data)
        (map-set consumer-purchases
            { consumer: tx-sender, product-id: product-id }
            {
                purchase-date: block-height,
                quantity: qty,
                rated: false
            }
        )
        (if (is-eq qty (get quantity product))
            (map-set products
                { product-id: product-id }
                (merge product {
                    current-stage: stage-sold,
                    quantity: u0
                })
            )
            (map-set products
                { product-id: product-id }
                (merge product { quantity: (- (get quantity product) qty) })
            )
        )
        (ok true)
    )
)

(define-public (rate-product (product-id uint) (rating uint))
    (let
        (
            (purchase (unwrap! (map-get? consumer-purchases { consumer: tx-sender, product-id: product-id }) err-unauthorized))
            (ratings (unwrap! (map-get? product-ratings { product-id: product-id }) err-not-found))
        )
        (asserts! (validate-product-exists product-id) err-not-found)
        (asserts! (not (get rated purchase)) err-already-exists)
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-data)
        (let
            (
                (new-total (+ (get total-ratings ratings) u1))
                (new-sum (+ (get sum-ratings ratings) rating))
            )
            (map-set product-ratings
                { product-id: product-id }
                {
                    total-ratings: new-total,
                    sum-ratings: new-sum,
                    average-rating: (/ new-sum new-total)
                }
            )
            (map-set consumer-purchases
                { consumer: tx-sender, product-id: product-id }
                (merge purchase { rated: true })
            )
            (ok true)
        )
    )
)

;; Read-Only Functions
(define-read-only (get-product (product-id uint))
    (ok (map-get? products { product-id: product-id }))
)

(define-read-only (get-supply-chain-stage (product-id uint) (stage uint))
    (ok (map-get? supply-chain-log { product-id: product-id, stage: stage }))
)

(define-read-only (get-handler-info (handler principal))
    (ok (map-get? authorized-handlers { handler: handler }))
)

(define-read-only (get-product-rating (product-id uint))
    (ok (map-get? product-ratings { product-id: product-id }))
)

(define-read-only (get-purchase-info (consumer principal) (product-id uint))
    (ok (map-get? consumer-purchases { consumer: consumer, product-id: product-id }))
)

(define-read-only (get-current-product-nonce)
    (ok (var-get product-nonce))
)

(define-read-only (is-product-expired (product-id uint))
    (match (map-get? products { product-id: product-id })
        product (ok (> block-height (get expiry-date product)))
        err-not-found
    )
)