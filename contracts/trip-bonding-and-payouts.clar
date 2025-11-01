;; Trip Bonding and Payouts Contract
;; Manages parametric insurance policies, trip registration, and automatic payouts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-policy-not-found (err u202))
(define-constant err-trip-not-found (err u203))
(define-constant err-insufficient-payment (err u204))
(define-constant err-policy-inactive (err u205))
(define-constant err-trip-already-ended (err u206))
(define-constant err-claim-already-processed (err u207))
(define-constant err-conditions-not-met (err u208))
(define-constant err-trip-active (err u209))
(define-constant err-invalid-parameters (err u210))

;; Minimum premium (in micro-STX)
(define-constant min-premium u1000000)

;; Data Variables
(define-data-var policy-count uint u0)
(define-data-var trip-count uint u0)
(define-data-var claim-count uint u0)
(define-data-var total-premiums-collected uint u0)
(define-data-var total-payouts-distributed uint u0)

;; Insurance Policies
(define-map policies
  { policy-id: uint }
  {
    owner: principal,
    region-id: uint,
    premium-amount: uint,
    coverage-amount: uint,
    wave-threshold: uint,        ;; in centimeters
    wind-threshold: uint,        ;; in knots
    storm-coverage: bool,
    min-storm-category: uint,
    active: bool,
    created-at: uint,
    total-trips: uint
  }
)

;; User Policy Index
(define-map user-policies
  { user: principal, index: uint }
  { policy-id: uint }
)

(define-map user-policy-count
  { user: principal }
  { count: uint }
)

;; Fishing Trips
(define-map trips
  { trip-id: uint }
  {
    policy-id: uint,
    fisherman: principal,
    region-id: uint,
    departure-block: uint,
    planned-return-block: uint,
    actual-return-block: uint,
    status: (string-ascii 20),   ;; "active", "completed", "claimed"
    claim-processed: bool,
    payout-amount: uint
  }
)

;; Policy Trip Index
(define-map policy-trips
  { policy-id: uint, trip-index: uint }
  { trip-id: uint }
)

;; Insurance Claims
(define-map claims
  { claim-id: uint }
  {
    trip-id: uint,
    policy-id: uint,
    claimant: principal,
    wave-height-at-claim: uint,
    wind-speed-at-claim: uint,
    storm-present: bool,
    storm-category: uint,
    triggered: bool,
    payout-amount: uint,
    processed-at: uint
  }
)

;; Contract Balance Pool
(define-data-var pool-balance uint u0)

;; Read-only functions

(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-trip (trip-id uint))
  (map-get? trips { trip-id: trip-id })
)

(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-user-policy-count (user principal))
  (default-to { count: u0 } (map-get? user-policy-count { user: user }))
)

(define-read-only (get-user-policy-at-index (user principal) (index uint))
  (map-get? user-policies { user: user, index: index })
)

(define-read-only (get-policy-trip-at-index (policy-id uint) (trip-index uint))
  (map-get? policy-trips { policy-id: policy-id, trip-index: trip-index })
)

(define-read-only (get-pool-balance)
  (ok (var-get pool-balance))
)

(define-read-only (get-policy-count)
  (ok (var-get policy-count))
)

(define-read-only (get-trip-count)
  (ok (var-get trip-count))
)

(define-read-only (get-claim-count)
  (ok (var-get claim-count))
)

(define-read-only (get-total-premiums)
  (ok (var-get total-premiums-collected))
)

(define-read-only (get-total-payouts)
  (ok (var-get total-payouts-distributed))
)

;; Public functions

(define-public (create-policy
  (region-id uint)
  (premium-amount uint)
  (coverage-amount uint)
  (wave-threshold uint)
  (wind-threshold uint)
  (storm-coverage bool)
  (min-storm-category uint)
)
  (begin
    (asserts! (>= premium-amount min-premium) err-invalid-parameters)
    (asserts! (> coverage-amount premium-amount) err-invalid-parameters)
    (asserts! (> wave-threshold u0) err-invalid-parameters)
    (asserts! (> wind-threshold u0) err-invalid-parameters)
    (asserts! (<= min-storm-category u5) err-invalid-parameters)
    
    (let
      (
        (new-policy-id (+ (var-get policy-count) u1))
        (user-count (get count (get-user-policy-count tx-sender)))
      )
      (map-set policies
        { policy-id: new-policy-id }
        {
          owner: tx-sender,
          region-id: region-id,
          premium-amount: premium-amount,
          coverage-amount: coverage-amount,
          wave-threshold: wave-threshold,
          wind-threshold: wind-threshold,
          storm-coverage: storm-coverage,
          min-storm-category: min-storm-category,
          active: true,
          created-at: stacks-block-height,
          total-trips: u0
        }
      )
      
      (map-set user-policies
        { user: tx-sender, index: user-count }
        { policy-id: new-policy-id }
      )
      
      (map-set user-policy-count
        { user: tx-sender }
        { count: (+ user-count u1) }
      )
      
      (var-set policy-count new-policy-id)
      (ok new-policy-id)
    )
  )
)

(define-public (deactivate-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
    )
    (asserts! (is-eq tx-sender (get owner policy)) err-not-authorized)
    (map-set policies
      { policy-id: policy-id }
      (merge policy { active: false })
    )
    (ok true)
  )
)

(define-public (register-trip (policy-id uint) (planned-return-block uint))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
      (premium (get premium-amount policy))
    )
    (asserts! (get active policy) err-policy-inactive)
    (asserts! (is-eq tx-sender (get owner policy)) err-not-authorized)
    (asserts! (> planned-return-block stacks-block-height) err-invalid-parameters)
    
    ;; Transfer premium to contract
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    
    (let
      (
        (new-trip-id (+ (var-get trip-count) u1))
        (trip-index (get total-trips policy))
      )
      (map-set trips
        { trip-id: new-trip-id }
        {
          policy-id: policy-id,
          fisherman: tx-sender,
          region-id: (get region-id policy),
          departure-block: stacks-block-height,
          planned-return-block: planned-return-block,
          actual-return-block: u0,
          status: "active",
          claim-processed: false,
          payout-amount: u0
        }
      )
      
      (map-set policy-trips
        { policy-id: policy-id, trip-index: trip-index }
        { trip-id: new-trip-id }
      )
      
      (map-set policies
        { policy-id: policy-id }
        (merge policy { total-trips: (+ trip-index u1) })
      )
      
      (var-set trip-count new-trip-id)
      (var-set pool-balance (+ (var-get pool-balance) premium))
      (var-set total-premiums-collected (+ (var-get total-premiums-collected) premium))
      
      (ok new-trip-id)
    )
  )
)

(define-public (end-trip (trip-id uint))
  (let
    (
      (trip (unwrap! (map-get? trips { trip-id: trip-id }) err-trip-not-found))
    )
    (asserts! (is-eq tx-sender (get fisherman trip)) err-not-authorized)
    (asserts! (is-eq (get status trip) "active") err-trip-already-ended)
    
    (map-set trips
      { trip-id: trip-id }
      (merge trip
        {
          actual-return-block: stacks-block-height,
          status: "completed"
        }
      )
    )
    (ok true)
  )
)

(define-public (process-claim
  (trip-id uint)
  (wave-height uint)
  (wind-speed uint)
  (storm-present bool)
  (storm-category uint)
)
  (let
    (
      (trip (unwrap! (map-get? trips { trip-id: trip-id }) err-trip-not-found))
      (policy (unwrap! (map-get? policies { policy-id: (get policy-id trip) }) err-policy-not-found))
    )
    (asserts! (not (get claim-processed trip)) err-claim-already-processed)
    (asserts! (or 
      (is-eq (get status trip) "active")
      (is-eq (get status trip) "completed")
    ) err-trip-already-ended)
    
    (let
      (
        (wave-triggered (>= wave-height (get wave-threshold policy)))
        (wind-triggered (>= wind-speed (get wind-threshold policy)))
        (storm-triggered (and 
          (get storm-coverage policy)
          storm-present
          (>= storm-category (get min-storm-category policy))
        ))
        (should-payout (or wave-triggered (or wind-triggered storm-triggered)))
        (payout (if should-payout (get coverage-amount policy) u0))
        (new-claim-id (+ (var-get claim-count) u1))
      )
      
      (map-set claims
        { claim-id: new-claim-id }
        {
          trip-id: trip-id,
          policy-id: (get policy-id trip),
          claimant: (get fisherman trip),
          wave-height-at-claim: wave-height,
          wind-speed-at-claim: wind-speed,
          storm-present: storm-present,
          storm-category: storm-category,
          triggered: should-payout,
          payout-amount: payout,
          processed-at: stacks-block-height
        }
      )
      
      (map-set trips
        { trip-id: trip-id }
        (merge trip
          {
            status: "claimed",
            claim-processed: true,
            payout-amount: payout
          }
        )
      )
      
      (var-set claim-count new-claim-id)
      
      (if should-payout
        (begin
          (asserts! (>= (var-get pool-balance) payout) err-insufficient-payment)
          (try! (as-contract (stx-transfer? payout tx-sender (get fisherman trip))))
          (var-set pool-balance (- (var-get pool-balance) payout))
          (var-set total-payouts-distributed (+ (var-get total-payouts-distributed) payout))
          (ok { triggered: true, payout: payout })
        )
        (ok { triggered: false, payout: u0 })
      )
    )
  )
)

(define-public (fund-pool (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set pool-balance (+ (var-get pool-balance) amount))
    (ok true)
  )
)

(define-public (withdraw-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= (var-get pool-balance) amount) err-insufficient-payment)
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (var-set pool-balance (- (var-get pool-balance) amount))
    (ok true)
  )
)

;; title: trip-bonding-and-payouts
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

