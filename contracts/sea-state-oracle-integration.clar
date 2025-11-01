;; Sea State Oracle Integration Contract
;; Manages satellite-based sea condition data for parametric insurance triggers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-data (err u102))
(define-constant err-data-too-old (err u103))
(define-constant err-oracle-not-found (err u104))
(define-constant err-region-not-found (err u105))
(define-constant err-duplicate-oracle (err u106))

;; Data validity period (in blocks, ~144 blocks = 24 hours)
(define-constant data-validity-period u144)

;; Data Variables
(define-data-var oracle-count uint u0)
(define-data-var region-count uint u0)
(define-data-var reading-count uint u0)

;; Oracle Registry
;; Tracks authorized oracles that can submit sea-state data
(define-map oracles
  { oracle-id: uint }
  {
    address: principal,
    name: (string-ascii 50),
    active: bool,
    total-submissions: uint,
    last-submission-block: uint
  }
)

;; Oracle Address Index
(define-map oracle-address-to-id
  { address: principal }
  { oracle-id: uint }
)

;; Regional Definitions
;; Defines geographic regions for localized sea-state monitoring
(define-map regions
  { region-id: uint }
  {
    name: (string-ascii 50),
    latitude-min: int,
    latitude-max: int,
    longitude-min: int,
    longitude-max: int,
    active: bool
  }
)

;; Sea State Readings
;; Stores current and historical sea-state conditions
(define-map sea-state-data
  { region-id: uint }
  {
    wave-height: uint,           ;; in centimeters
    wind-speed: uint,            ;; in knots
    storm-present: bool,
    storm-category: uint,        ;; 0 = none, 1-5 = severity
    temperature: int,            ;; in celsius * 10
    last-updated: uint,          ;; block height
    last-oracle: uint            ;; oracle-id that submitted
  }
)

;; Historical Reading Archive
(define-map reading-history
  { reading-id: uint }
  {
    region-id: uint,
    wave-height: uint,
    wind-speed: uint,
    storm-present: bool,
    storm-category: uint,
    temperature: int,
    timestamp: uint,
    oracle-id: uint
  }
)

;; Storm Alerts
(define-map active-storms
  { region-id: uint }
  {
    storm-id: (string-ascii 20),
    category: uint,
    detected-at: uint,
    last-updated: uint
  }
)

;; Read-only functions

(define-read-only (get-oracle (oracle-id uint))
  (map-get? oracles { oracle-id: oracle-id })
)

(define-read-only (get-oracle-by-address (address principal))
  (match (map-get? oracle-address-to-id { address: address })
    oracle-record (map-get? oracles { oracle-id: (get oracle-id oracle-record) })
    none
  )
)

(define-read-only (get-region (region-id uint))
  (map-get? regions { region-id: region-id })
)

(define-read-only (get-sea-state (region-id uint))
  (map-get? sea-state-data { region-id: region-id })
)

(define-read-only (get-reading-history (reading-id uint))
  (map-get? reading-history { reading-id: reading-id })
)

(define-read-only (get-active-storm (region-id uint))
  (map-get? active-storms { region-id: region-id })
)

(define-read-only (is-data-fresh (region-id uint))
  (match (map-get? sea-state-data { region-id: region-id })
    data (let
      ((age (- stacks-block-height (get last-updated data))))
      (ok (< age data-validity-period))
    )
    (err err-region-not-found)
  )
)

(define-read-only (get-conditions-severity (region-id uint))
  (match (map-get? sea-state-data { region-id: region-id })
    data (let
      (
        (wave-score (if (> (get wave-height data) u300) u3 
                     (if (> (get wave-height data) u200) u2 
                     (if (> (get wave-height data) u100) u1 u0))))
        (wind-score (if (> (get wind-speed data) u40) u3 
                     (if (> (get wind-speed data) u25) u2 
                     (if (> (get wind-speed data) u15) u1 u0))))
        (storm-score (if (get storm-present data) (get storm-category data) u0))
      )
      (ok (+ wave-score (+ wind-score storm-score)))
    )
    (err err-region-not-found)
  )
)

(define-read-only (get-oracle-count)
  (ok (var-get oracle-count))
)

(define-read-only (get-region-count)
  (ok (var-get region-count))
)

(define-read-only (get-reading-count)
  (ok (var-get reading-count))
)

;; Public functions

(define-public (register-oracle (address principal) (name (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? oracle-address-to-id { address: address })) err-duplicate-oracle)
    (let
      ((new-id (+ (var-get oracle-count) u1)))
      (map-set oracles
        { oracle-id: new-id }
        {
          address: address,
          name: name,
          active: true,
          total-submissions: u0,
          last-submission-block: u0
        }
      )
      (map-set oracle-address-to-id { address: address } { oracle-id: new-id })
      (var-set oracle-count new-id)
      (ok new-id)
    )
  )
)

(define-public (deactivate-oracle (oracle-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? oracles { oracle-id: oracle-id })
      oracle-data
        (begin
          (map-set oracles
            { oracle-id: oracle-id }
            (merge oracle-data { active: false })
          )
          (ok true)
        )
      err-oracle-not-found
    )
  )
)

(define-public (register-region (name (string-ascii 50)) (lat-min int) (lat-max int) (lon-min int) (lon-max int))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      ((new-id (+ (var-get region-count) u1)))
      (map-set regions
        { region-id: new-id }
        {
          name: name,
          latitude-min: lat-min,
          latitude-max: lat-max,
          longitude-min: lon-min,
          longitude-max: lon-max,
          active: true
        }
      )
      (var-set region-count new-id)
      (ok new-id)
    )
  )
)

(define-public (submit-sea-state
  (region-id uint)
  (wave-height uint)
  (wind-speed uint)
  (storm-present bool)
  (storm-category uint)
  (temperature int)
)
  (let
    (
      (oracle-lookup (map-get? oracle-address-to-id { address: tx-sender }))
    )
    (asserts! (is-some oracle-lookup) err-not-authorized)
    (let
      (
        (oracle-id (get oracle-id (unwrap-panic oracle-lookup)))
        (oracle-data (unwrap! (map-get? oracles { oracle-id: oracle-id }) err-oracle-not-found))
      )
      (asserts! (get active oracle-data) err-not-authorized)
      (asserts! (is-some (map-get? regions { region-id: region-id })) err-region-not-found)
      (asserts! (<= storm-category u5) err-invalid-data)
      
      ;; Update sea-state data
      (map-set sea-state-data
        { region-id: region-id }
        {
          wave-height: wave-height,
          wind-speed: wind-speed,
          storm-present: storm-present,
          storm-category: storm-category,
          temperature: temperature,
          last-updated: stacks-block-height,
          last-oracle: oracle-id
        }
      )
      
      ;; Archive reading
      (let
        ((new-reading-id (+ (var-get reading-count) u1)))
        (map-set reading-history
          { reading-id: new-reading-id }
          {
            region-id: region-id,
            wave-height: wave-height,
            wind-speed: wind-speed,
            storm-present: storm-present,
            storm-category: storm-category,
            temperature: temperature,
            timestamp: stacks-block-height,
            oracle-id: oracle-id
          }
        )
        (var-set reading-count new-reading-id)
      )
      
      ;; Update oracle stats
      (map-set oracles
        { oracle-id: oracle-id }
        (merge oracle-data
          {
            total-submissions: (+ (get total-submissions oracle-data) u1),
            last-submission-block: stacks-block-height
          }
        )
      )
      
      (ok true)
    )
  )
)

(define-public (report-storm (region-id uint) (storm-id (string-ascii 20)) (category uint))
  (let
    (
      (oracle-lookup (map-get? oracle-address-to-id { address: tx-sender }))
    )
    (asserts! (is-some oracle-lookup) err-not-authorized)
    (let
      (
        (oracle-id (get oracle-id (unwrap-panic oracle-lookup)))
        (oracle-data (unwrap! (map-get? oracles { oracle-id: oracle-id }) err-oracle-not-found))
      )
      (asserts! (get active oracle-data) err-not-authorized)
      (asserts! (is-some (map-get? regions { region-id: region-id })) err-region-not-found)
      (asserts! (and (>= category u1) (<= category u5)) err-invalid-data)
      
      (map-set active-storms
        { region-id: region-id }
        {
          storm-id: storm-id,
          category: category,
          detected-at: stacks-block-height,
          last-updated: stacks-block-height
        }
      )
      (ok true)
    )
  )
)

(define-public (clear-storm (region-id uint))
  (let
    (
      (oracle-lookup (map-get? oracle-address-to-id { address: tx-sender }))
    )
    (asserts! (is-some oracle-lookup) err-not-authorized)
    (let
      (
        (oracle-id (get oracle-id (unwrap-panic oracle-lookup)))
        (oracle-data (unwrap! (map-get? oracles { oracle-id: oracle-id }) err-oracle-not-found))
      )
      (asserts! (get active oracle-data) err-not-authorized)
      (map-delete active-storms { region-id: region-id })
      (ok true)
    )
  )
)

;; title: sea-state-oracle-integration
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

