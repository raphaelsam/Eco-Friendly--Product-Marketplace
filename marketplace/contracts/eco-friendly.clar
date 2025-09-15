;; Eco-Friendly Product Marketplace Smart Contract

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-funds (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-already-exists (err u105))

;; Data Variables
(define-data-var marketplace-fee uint u250) ;; 2.5% fee
(define-data-var next-product-id uint u1)
(define-data-var total-revenue uint u0)

;; Data Maps
(define-map products
  { product-id: uint }
  {
    seller: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    price: uint,
    eco-score: uint, ;; 1-100 eco-friendliness rating
    category: (string-ascii 32),
    stock: uint,
    active: bool,
    total-sales: uint,
    created-at: uint
  }
)

(define-map user-profiles
  { user: principal }
  {
    name: (string-ascii 64),
    eco-points: uint,
    total-purchases: uint,
    seller-rating: uint,
    verified-eco-seller: bool,
    joined-at: uint
  }
)

(define-map purchases
  { buyer: principal, product-id: uint, purchase-id: uint }
  {
    quantity: uint,
    total-cost: uint,
    timestamp: uint,
    reviewed: bool
  }
)

(define-map product-reviews
  { product-id: uint, reviewer: principal }
  {
    rating: uint, ;; 1-5 stars
    eco-rating: uint, ;; 1-5 eco-friendliness
    comment: (string-ascii 256),
    timestamp: uint
  }
)

(define-map eco-certifications
  { product-id: uint }
  {
    certification-type: (string-ascii 32),
    issuer: (string-ascii 64),
    valid-until: uint,
    verified: bool
  }
)

;; Private Functions
(define-private (calculate-fee (amount uint))
  (/ (* amount (var-get marketplace-fee)) u10000)
)

(define-private (award-eco-points (user principal) (points uint))
  (match (map-get? user-profiles { user: user })
    profile (map-set user-profiles { user: user }
      (merge profile { eco-points: (+ (get eco-points profile) points) }))
    (map-set user-profiles { user: user }
      { name: "", eco-points: points, total-purchases: u0, 
        seller-rating: u0, verified-eco-seller: false, joined-at: block-height })
  )
)

(define-private (is-valid-string (str (string-ascii 256)))
  (> (len str) u0)
)

;; Public Functions

;; User Management
(define-public (register-user (name (string-ascii 64)))
  (let ((user tx-sender))
    (asserts! (is-none (map-get? user-profiles { user: user })) err-already-exists)
    (asserts! (is-valid-string name) err-invalid-input)
    (ok (map-set user-profiles { user: user }
      { name: name, eco-points: u0, total-purchases: u0,
        seller-rating: u0, verified-eco-seller: false, joined-at: block-height }))
  )
)

;; Product Management
(define-public (list-product 
  (name (string-ascii 64))
  (description (string-ascii 256))
  (price uint)
  (eco-score uint)
  (category (string-ascii 32))
  (stock uint))
  (let ((product-id (var-get next-product-id)))
    (asserts! (and (> price u0) (<= eco-score u100) (> stock u0)) err-invalid-input)
    (asserts! (is-valid-string name) err-invalid-input)
    (asserts! (is-valid-string description) err-invalid-input)
    (asserts! (is-valid-string category) err-invalid-input)
    (asserts! (<= price u1000000000) err-invalid-input) ;; Max price limit
    (asserts! (<= stock u1000000) err-invalid-input) ;; Max stock limit
    (map-set products { product-id: product-id }
      { seller: tx-sender, name: name, description: description,
        price: price, eco-score: eco-score, category: category,
        stock: stock, active: true, total-sales: u0, created-at: block-height })
    (var-set next-product-id (+ product-id u1))
    (ok product-id)
  )
)

(define-public (update-product-stock (product-id uint) (new-stock uint))
  (begin
    (asserts! (> product-id u0) err-invalid-input)
    (asserts! (<= new-stock u1000000) err-invalid-input)
    (match (map-get? products { product-id: product-id })
      product (begin
        (asserts! (is-eq (get seller product) tx-sender) err-unauthorized)
        (ok (map-set products { product-id: product-id }
          (merge product { stock: new-stock }))))
      err-not-found
    )
  )
)

;; Purchase System
(define-public (purchase-product (product-id uint) (quantity uint))
  (begin
    (asserts! (> product-id u0) err-invalid-input)
    (asserts! (and (> quantity u0) (<= quantity u1000)) err-invalid-input)
    (match (map-get? products { product-id: product-id })
      product (let (
        (total-cost (* (get price product) quantity))
        (fee (calculate-fee total-cost))
        (seller-amount (- total-cost fee))
        (buyer tx-sender)
        (seller (get seller product))
      )
        (asserts! (get active product) err-not-found)
        (asserts! (>= (get stock product) quantity) err-insufficient-funds)
        (asserts! (not (is-eq buyer seller)) err-unauthorized)
        
        ;; Transfer payment
        (try! (stx-transfer? seller-amount buyer seller))
        (try! (stx-transfer? fee buyer contract-owner))
        
        ;; Update product stock and sales
        (map-set products { product-id: product-id }
          (merge product { 
            stock: (- (get stock product) quantity),
            total-sales: (+ (get total-sales product) quantity)
          }))
        
        ;; Record purchase
        (map-set purchases 
          { buyer: buyer, product-id: product-id, purchase-id: block-height }
          { quantity: quantity, total-cost: total-cost, 
            timestamp: block-height, reviewed: false })
        
        ;; Award eco-points based on eco-score
        (award-eco-points buyer (* quantity (get eco-score product)))
        
        ;; Update user purchase count
        (match (map-get? user-profiles { user: buyer })
          profile (map-set user-profiles { user: buyer }
            (merge profile { total-purchases: (+ (get total-purchases profile) u1) }))
          true)
        
        (var-set total-revenue (+ (var-get total-revenue) fee))
        (ok true)
      )
      err-not-found
    )
  )
)

;; Review System
(define-public (add-review 
  (product-id uint) 
  (rating uint) 
  (eco-rating uint) 
  (comment (string-ascii 256)))
  (let ((reviewer tx-sender))
    (asserts! (> product-id u0) err-invalid-input)
    (asserts! (and (<= rating u5) (>= rating u1)) err-invalid-input)
    (asserts! (and (<= eco-rating u5) (>= eco-rating u1)) err-invalid-input)
    (asserts! (is-valid-string comment) err-invalid-input)
    (asserts! (is-some (map-get? products { product-id: product-id })) err-not-found)
    
    (ok (map-set product-reviews { product-id: product-id, reviewer: reviewer }
      { rating: rating, eco-rating: eco-rating, comment: comment, timestamp: block-height }))
  )
)

;; Eco-Certification System
(define-public (add-eco-certification 
  (product-id uint)
  (cert-type (string-ascii 32))
  (issuer (string-ascii 64))
  (valid-until uint))
  (begin
    (asserts! (> product-id u0) err-invalid-input)
    (asserts! (is-valid-string cert-type) err-invalid-input)
    (asserts! (is-valid-string issuer) err-invalid-input)
    (asserts! (> valid-until block-height) err-invalid-input)
    (match (map-get? products { product-id: product-id })
      product (begin
        (asserts! (is-eq (get seller product) tx-sender) err-unauthorized)
        (ok (map-set eco-certifications { product-id: product-id }
          { certification-type: cert-type, issuer: issuer, 
            valid-until: valid-until, verified: false })))
      err-not-found
    )
  )
)

;; Admin Functions
(define-public (verify-eco-certification (product-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> product-id u0) err-invalid-input)
    (match (map-get? eco-certifications { product-id: product-id })
      cert (ok (map-set eco-certifications { product-id: product-id }
        (merge cert { verified: true })))
      err-not-found)
  )
)

(define-public (verify-eco-seller (seller principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? user-profiles { user: seller })
      profile (ok (map-set user-profiles { user: seller }
        (merge profile { verified-eco-seller: true })))
      err-not-found)
  )
)

(define-public (update-marketplace-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-input) ;; Max 10% fee
    (ok (var-set marketplace-fee new-fee))
  )
)

;; Read-Only Functions
(define-read-only (get-product (product-id uint))
  (map-get? products { product-id: product-id })
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

(define-read-only (get-product-review (product-id uint) (reviewer principal))
  (map-get? product-reviews { product-id: product-id, reviewer: reviewer })
)

(define-read-only (get-eco-certification (product-id uint))
  (map-get? eco-certifications { product-id: product-id })
)

(define-read-only (get-marketplace-stats)
  { 
    total-products: (- (var-get next-product-id) u1),
    marketplace-fee: (var-get marketplace-fee),
    total-revenue: (var-get total-revenue)
  }
)