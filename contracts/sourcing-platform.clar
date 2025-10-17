;; Procurement Services Smart Contract
;; Manages sourcing platform with vendor management, contract negotiation, purchase processing, and supplier performance

;; Data structures
(define-map vendors
  { vendor-id: uint }
  {
    vendor-name: (string-ascii 100),
    contact-info: (string-ascii 200),
    category: (string-ascii 50),
    rating: uint,
    status: (string-ascii 20),
    registered-at: uint
  }
)

(define-map contracts
  { contract-id: uint }
  {
    vendor-id: uint,
    buyer: principal,
    contract-terms: (string-ascii 500),
    value: uint,
    start-date: uint,
    end-date: uint,
    status: (string-ascii 20)
  }
)

(define-map purchase-orders
  { order-id: uint }
  {
    contract-id: uint,
    buyer: principal,
    vendor-id: uint,
    items: (string-ascii 300),
    quantity: uint,
    unit-price: uint,
    total-amount: uint,
    order-date: uint,
    delivery-date: uint,
    status: (string-ascii 20)
  }
)

(define-map supplier-performance
  { performance-id: uint }
  {
    vendor-id: uint,
    contract-id: uint,
    delivery-score: uint,
    quality-score: uint,
    compliance-score: uint,
    overall-rating: uint,
    evaluation-date: uint,
    evaluator: principal
  }
)

(define-map negotiations
  { negotiation-id: uint }
  {
    vendor-id: uint,
    buyer: principal,
    initial-terms: (string-ascii 300),
    proposed-terms: (string-ascii 300),
    final-terms: (optional (string-ascii 300)),
    status: (string-ascii 20),
    started-at: uint,
    completed-at: (optional uint)
  }
)

;; Data variables
(define-data-var next-vendor-id uint u1)
(define-data-var next-contract-id uint u1)
(define-data-var next-order-id uint u1)
(define-data-var next-performance-id uint u1)
(define-data-var next-negotiation-id uint u1)
(define-data-var contract-owner principal tx-sender)

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-VENDOR-NOT-FOUND (err u101))
(define-constant ERR-CONTRACT-NOT-FOUND (err u102))
(define-constant ERR-ORDER-NOT-FOUND (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-INVALID-RATING (err u105))
(define-constant ERR-CONTRACT-EXPIRED (err u106))

;; Read-only functions
(define-read-only (get-vendor (vendor-id uint))
  (map-get? vendors { vendor-id: vendor-id })
)

(define-read-only (get-contract (contract-id uint))
  (map-get? contracts { contract-id: contract-id })
)

(define-read-only (get-purchase-order (order-id uint))
  (map-get? purchase-orders { order-id: order-id })
)

(define-read-only (get-performance (performance-id uint))
  (map-get? supplier-performance { performance-id: performance-id })
)

(define-read-only (get-negotiation (negotiation-id uint))
  (map-get? negotiations { negotiation-id: negotiation-id })
)

(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Public functions
(define-public (register-vendor (vendor-name (string-ascii 100)) (contact-info (string-ascii 200)) (category (string-ascii 50)))
  (let
    (
      (vendor-id (var-get next-vendor-id))
    )
    (map-set vendors
      { vendor-id: vendor-id }
      {
        vendor-name: vendor-name,
        contact-info: contact-info,
        category: category,
        rating: u0,
        status: "active",
        registered-at: stacks-block-height
      }
    )
    (var-set next-vendor-id (+ vendor-id u1))
    (ok vendor-id)
  )
)

(define-public (start-negotiation (vendor-id uint) (initial-terms (string-ascii 300)))
  (let
    (
      (vendor-data (unwrap! (map-get? vendors { vendor-id: vendor-id }) ERR-VENDOR-NOT-FOUND))
      (negotiation-id (var-get next-negotiation-id))
    )
    (map-set negotiations
      { negotiation-id: negotiation-id }
      {
        vendor-id: vendor-id,
        buyer: tx-sender,
        initial-terms: initial-terms,
        proposed-terms: initial-terms,
        final-terms: none,
        status: "in-progress",
        started-at: stacks-block-height,
        completed-at: none
      }
    )
    (var-set next-negotiation-id (+ negotiation-id u1))
    (ok negotiation-id)
  )
)

(define-public (update-negotiation-terms (negotiation-id uint) (new-terms (string-ascii 300)))
  (let
    (
      (negotiation-data (unwrap! (map-get? negotiations { negotiation-id: negotiation-id }) ERR-CONTRACT-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender (get buyer negotiation-data)) (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
    (map-set negotiations
      { negotiation-id: negotiation-id }
      (merge negotiation-data { proposed-terms: new-terms })
    )
    (ok true)
  )
)

(define-public (finalize-negotiation (negotiation-id uint) (final-terms (string-ascii 300)))
  (let
    (
      (negotiation-data (unwrap! (map-get? negotiations { negotiation-id: negotiation-id }) ERR-CONTRACT-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender (get buyer negotiation-data)) (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
    (map-set negotiations
      { negotiation-id: negotiation-id }
      (merge negotiation-data { 
        final-terms: (some final-terms),
        status: "completed",
        completed-at: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

(define-public (create-contract (vendor-id uint) (contract-terms (string-ascii 500)) (value uint) (start-date uint) (end-date uint))
  (let
    (
      (vendor-data (unwrap! (map-get? vendors { vendor-id: vendor-id }) ERR-VENDOR-NOT-FOUND))
      (contract-id (var-get next-contract-id))
    )
    (asserts! (> value u0) ERR-INVALID-AMOUNT)
    (map-set contracts
      { contract-id: contract-id }
      {
        vendor-id: vendor-id,
        buyer: tx-sender,
        contract-terms: contract-terms,
        value: value,
        start-date: start-date,
        end-date: end-date,
        status: "active"
      }
    )
    (var-set next-contract-id (+ contract-id u1))
    (ok contract-id)
  )
)

(define-public (create-purchase-order (contract-id uint) (items (string-ascii 300)) (quantity uint) (unit-price uint) (delivery-date uint))
  (let
    (
      (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) ERR-CONTRACT-NOT-FOUND))
      (order-id (var-get next-order-id))
      (total-amount (* quantity unit-price))
    )
    (asserts! (is-eq tx-sender (get buyer contract-data)) ERR-NOT-AUTHORIZED)
    (asserts! (> quantity u0) ERR-INVALID-AMOUNT)
    (asserts! (> unit-price u0) ERR-INVALID-AMOUNT)
    (asserts! (is-eq (get status contract-data) "active") ERR-CONTRACT-EXPIRED)
    (map-set purchase-orders
      { order-id: order-id }
      {
        contract-id: contract-id,
        buyer: tx-sender,
        vendor-id: (get vendor-id contract-data),
        items: items,
        quantity: quantity,
        unit-price: unit-price,
        total-amount: total-amount,
        order-date: stacks-block-height,
        delivery-date: delivery-date,
        status: "pending"
      }
    )
    (var-set next-order-id (+ order-id u1))
    (ok order-id)
  )
)

(define-public (update-order-status (order-id uint) (new-status (string-ascii 20)))
  (let
    (
      (order-data (unwrap! (map-get? purchase-orders { order-id: order-id }) ERR-ORDER-NOT-FOUND))
      (contract-data (unwrap! (map-get? contracts { contract-id: (get contract-id order-data) }) ERR-CONTRACT-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender (get buyer order-data)) (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
    (map-set purchase-orders
      { order-id: order-id }
      (merge order-data { status: new-status })
    )
    (ok true)
  )
)

(define-public (evaluate-supplier-performance (vendor-id uint) (contract-id uint) (delivery-score uint) (quality-score uint) (compliance-score uint))
  (let
    (
      (vendor-data (unwrap! (map-get? vendors { vendor-id: vendor-id }) ERR-VENDOR-NOT-FOUND))
      (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) ERR-CONTRACT-NOT-FOUND))
      (performance-id (var-get next-performance-id))
      (overall-rating (/ (+ delivery-score quality-score compliance-score) u3))
    )
    (asserts! (is-eq tx-sender (get buyer contract-data)) ERR-NOT-AUTHORIZED)
    (asserts! (and (<= delivery-score u100) (<= quality-score u100) (<= compliance-score u100)) ERR-INVALID-RATING)
    (map-set supplier-performance
      { performance-id: performance-id }
      {
        vendor-id: vendor-id,
        contract-id: contract-id,
        delivery-score: delivery-score,
        quality-score: quality-score,
        compliance-score: compliance-score,
        overall-rating: overall-rating,
        evaluation-date: stacks-block-height,
        evaluator: tx-sender
      }
    )
    (map-set vendors
      { vendor-id: vendor-id }
      (merge vendor-data { rating: overall-rating })
    )
    (var-set next-performance-id (+ performance-id u1))
    (ok performance-id)
  )
)

(define-public (update-vendor-status (vendor-id uint) (new-status (string-ascii 20)))
  (let
    (
      (vendor-data (unwrap! (map-get? vendors { vendor-id: vendor-id }) ERR-VENDOR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set vendors
      { vendor-id: vendor-id }
      (merge vendor-data { status: new-status })
    )
    (ok true)
  )
)


;; title: sourcing-platform
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

